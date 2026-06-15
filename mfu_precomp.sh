#!/usr/bin/env bash
# =============================================================================
# mfu_precomp.sh — MFUnit Pre-Compiler / Mock Injector
# Micro Focus COBOL 9 / MFUnit
# =============================================================================
# USO:
#   ./mfu_precomp.sh <arquivo_fonte.cbl> [script_compilacao.sh]
#
# DESCRIÇÃO:
#   Lê marcadores em formato de comentário COBOL no arquivo fonte,
#   injeta código de mock/seam no arquivo copiado, e chama o script
#   de compilação apontando para o fonte modificado.
# =============================================================================

set -euo pipefail

# =============================================================================
# CONFIGURAÇÕES — ajuste conforme necessário
# =============================================================================

# Caractere de comentário COBOL (coluna 7)
MFU_COMMENT_CHAR="*@>"

# Prefixo global de todos os marcadores
MFU_PREFIX="MFU-"

# Separadores
MFU_SEP_MOCK="MOCK-"
MFU_SEP_SEAM="SEAM"

# Subtipos de MOCK
MFU_TYPE_PERFORM="PERFORM"
MFU_TYPE_SQL="SQL"
MFU_TYPE_CALL="CALL"
MFU_TYPE_STOPR="STOPR"
MFU_TYPE_CURSOR="CURSOR"

# Subtipo SEAM especial
MFU_TYPE_RECURSIVE="RECURSIVE"

# Subtipos de COPY inject
MFU_TYPE_COPY_WS="COPY-WS"
MFU_TYPE_COPY_PROC="COPY-PROC"

# Padrão completo de prefixo de marcador (sem o subtipo)
# Ex: "*MFU-MOCK-" ou "*MFU-SEAM"
MFU_MARKER_BASE="${MFU_COMMENT_CHAR}${MFU_PREFIX}"

# Nome do subdiretório criado para o fonte modificado
MFU_SUBDIR="mfu_build"

# =============================================================================
# FUNÇÕES UTILITÁRIAS
# =============================================================================

log_info()  { echo "[MFU INFO]  $*"; }
log_ok()    { echo "[MFU OK]    $*"; }
log_error() { echo "[MFU ERRO]  $*" >&2; }

# Aborta tudo: remove pasta de build e sai com erro
abort() {
    log_error "$1"
    if [[ -n "${BUILD_DIR:-}" && -d "$BUILD_DIR" ]]; then
        log_info "Removendo pasta de build: $BUILD_DIR"
        rm -rf "$BUILD_DIR"
    fi
    exit 1
}

# Verifica se linha é um marcador MFU (ignora case)
is_marker() {
    local line="$1"
    # Remove espaços à esquerda e verifica prefixo
    local stripped
    stripped=$(echo "$line" | sed 's/^[[:space:]]*//')
    [[ "$stripped" == ${MFU_MARKER_BASE}* ]]
}

# Extrai o tipo do marcador (tudo após MFU_MARKER_BASE até ":" ou fim)
get_marker_type() {
    local line="$1"
    local stripped
    stripped=$(echo "$line" | sed 's/^[[:space:]]*//')
    # Remove prefixo base
    local rest="${stripped#${MFU_MARKER_BASE}}"
    # Pega até ":" ou fim da linha
    echo "${rest%%:*}" | tr -d ' '
}

# Extrai o argumento do marcador (após ":")
get_marker_arg() {
    local line="$1"
    if [[ "$line" == *:* ]]; then
        echo "${line#*:}" | tr -d ' \t\r'
    else
        echo ""
    fi
}

# Indentação padrão para código COBOL Area B (colunas 12+)
INDENT="           "

# =============================================================================
# VALIDAÇÃO DE ARGUMENTOS
# =============================================================================

[[ $# -lt 1 ]] && abort "Uso: $0 <arquivo_fonte.cbl> [script_compilacao.sh]"

SOURCE_FILE="$1"
COMPILE_SCRIPT="${2:-}"

[[ ! -f "$SOURCE_FILE" ]] && abort "Arquivo fonte não encontrado: $SOURCE_FILE"

SOURCE_DIR=$(dirname "$(realpath "$SOURCE_FILE")")
SOURCE_NAME=$(basename "$SOURCE_FILE")
SOURCE_BASE="${SOURCE_NAME%.*}"
SOURCE_EXT="${SOURCE_NAME##*.}"

BUILD_DIR="${SOURCE_DIR}/${MFU_SUBDIR}"
BUILD_FILE="${BUILD_DIR}/${SOURCE_NAME}"

# =============================================================================
# PASSO 1 — Criar subpasta e copiar fonte
# =============================================================================

log_info "Criando pasta de build: $BUILD_DIR"
mkdir -p "$BUILD_DIR" || abort "Falha ao criar pasta: $BUILD_DIR"

log_info "Copiando fonte: $SOURCE_FILE → $BUILD_FILE"
cp "$SOURCE_FILE" "$BUILD_FILE" || abort "Falha ao copiar fonte."

log_ok "Fonte copiado com sucesso."

# =============================================================================
# PASSO 2 — Varredura e injeção de marcadores
# =============================================================================

log_info "Iniciando varredura de marcadores..."

# Arquivo temporário para construção linha a linha
TMP_FILE="${BUILD_DIR}/.mfu_tmp_${SOURCE_BASE}.cbl"

# Flags e estado
PENDING_MARKER=""       # tipo do marcador pendente para próxima linha relevante
PENDING_ARG=""          # argumento do marcador pendente
IN_EXEC_SQL=false       # dentro de bloco EXEC SQL sendo mockado
SQL_MOCK_ARG=""         # nome do CALL para o SQL mock atual
SQL_BUFFER=()           # linhas do bloco EXEC SQL acumuladas
IN_MOCK_PERFORM=false   # dentro de parágrafo sendo mockado
PERFORM_CALL_NAME=""    # nome do CALL a injetar no parágrafo
PERFORM_FIRST=true      # ainda não injetou o CALL no parágrafo
FOUND_RECURSIVE=false   # marcador RECURSIVE encontrado

# Contadores para relatório
COUNT_PERFORM=0
COUNT_SQL=0
COUNT_CALL=0
COUNT_STOPR=0
COUNT_CURSOR=0
COUNT_SEAM=0
COUNT_RECURSIVE=0
COUNT_COPY_WS=0
COUNT_COPY_PROC=0

> "$TMP_FILE"

process_line() {
    local line="$1"
    local lineno="$2"

    # ------------------------------------------------------------------
    # Detecta marcador MFU
    # ------------------------------------------------------------------
    if is_marker "$line"; then
        local mtype marg
        mtype=$(get_marker_type "$line")
        marg=$(get_marker_arg "$line")

        case "$mtype" in

            # ----------------------------------------------------------
            # MOCK-PERFORM
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_PERFORM}")
                [[ -z "$marg" ]] && abort "Linha $lineno: MOCK-PERFORM requer nome do CALL (ex: *MFU-MOCK-PERFORM: MINHA-ROTINA)"
                PENDING_MARKER="MOCK-PERFORM"
                PENDING_ARG="$marg"
                log_info "Linha $lineno: MOCK-PERFORM → CALL '$marg' será injetado no próximo parágrafo"
                # Marcador é comentário, não vai para saída
                ;;

            # ----------------------------------------------------------
            # MOCK-SQL
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_SQL}")
                [[ -z "$marg" ]] && abort "Linha $lineno: MOCK-SQL requer nome do CALL (ex: *MFU-MOCK-SQL: BUSCA-CLI)"
                PENDING_MARKER="MOCK-SQL"
                PENDING_ARG="$marg"
                log_info "Linha $lineno: MOCK-SQL → próximo EXEC SQL será encapsulado com CALL '$marg'"
                ;;

            # ----------------------------------------------------------
            # MOCK-CALL
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_CALL}")
                [[ -z "$marg" ]] && abort "Linha $lineno: MOCK-CALL requer nome do CALL substituto"
                PENDING_MARKER="MOCK-CALL"
                PENDING_ARG="$marg"
                log_info "Linha $lineno: MOCK-CALL → próxima instrução CALL será prefixada com CALL '$marg'"
                ;;

            # ----------------------------------------------------------
            # MOCK-STOPR
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_STOPR}")
                PENDING_MARKER="MOCK-STOPR"
                PENDING_ARG=""
                log_info "Linha $lineno: MOCK-STOPR → próximo STOP RUN será substituído por GOBACK"
                ;;

            # ----------------------------------------------------------
            # MOCK-CURSOR (OPEN/CLOSE/FETCH — tratamento idêntico ao SQL)
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_CURSOR}")
                [[ -z "$marg" ]] && abort "Linha $lineno: MOCK-CURSOR requer nome do CALL"
                PENDING_MARKER="MOCK-SQL"   # reutiliza mesma lógica de encapsulamento
                PENDING_ARG="$marg"
                log_info "Linha $lineno: MOCK-CURSOR → próximo EXEC SQL (cursor) encapsulado com CALL '$marg'"
                COUNT_CURSOR=$((COUNT_CURSOR + 1))
                ;;

            # ----------------------------------------------------------
            # SEAM livre
            # ----------------------------------------------------------
            "${MFU_SEP_SEAM}")
                [[ -z "$marg" ]] && abort "Linha $lineno: SEAM requer nome do CALL (ex: *MFU-SEAM: MEU-PONTO)"
                PENDING_MARKER="SEAM"
                PENDING_ARG="$marg"
                log_info "Linha $lineno: SEAM → CALL '$marg' será inserido antes da próxima instrução"
                ;;

            # ----------------------------------------------------------
            # SEAM-RECURSIVE
            # ----------------------------------------------------------
            "${MFU_SEP_SEAM}-${MFU_TYPE_RECURSIVE}")
                PENDING_MARKER="RECURSIVE"
                PENDING_ARG=""
                FOUND_RECURSIVE=true
                log_info "Linha $lineno: RECURSIVE → PROGRAM-ID receberá cláusula RECURSIVE"
                COUNT_RECURSIVE=$((COUNT_RECURSIVE + 1))
                ;;

            # ----------------------------------------------------------
            # COPY-WS
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_COPY_WS}" | "${MFU_SEP_SEAM}-${MFU_TYPE_COPY_WS}" | "${MFU_TYPE_COPY_WS}")
                [[ -z "$marg" ]] && abort "Linha $lineno: COPY-WS requer nome do arquivo COPY"
                PENDING_MARKER="COPY-WS"
                PENDING_ARG="$marg"
                local copy_src="${SOURCE_DIR}/${marg}"
                [[ ! -f "$copy_src" ]] && abort "Linha $lineno: Arquivo COPY-WS não encontrado: $copy_src"
                cp "$copy_src" "${BUILD_DIR}/" || abort "Falha ao copiar COPY-WS: $copy_src"
                log_info "Linha $lineno: COPY-WS → '$marg' copiado para build dir"
                COUNT_COPY_WS=$((COUNT_COPY_WS + 1))
                ;;

            # ----------------------------------------------------------
            # COPY-PROC
            # ----------------------------------------------------------
            "${MFU_SEP_MOCK}${MFU_TYPE_COPY_PROC}" | "${MFU_SEP_SEAM}-${MFU_TYPE_COPY_PROC}" | "${MFU_TYPE_COPY_PROC}")
                [[ -z "$marg" ]] && abort "Linha $lineno: COPY-PROC requer nome do arquivo COPY"
                PENDING_MARKER="COPY-PROC"
                PENDING_ARG="$marg"
                local copy_src="${SOURCE_DIR}/${marg}"
                [[ ! -f "$copy_src" ]] && abort "Linha $lineno: Arquivo COPY-PROC não encontrado: $copy_src"
                cp "$copy_src" "${BUILD_DIR}/" || abort "Falha ao copiar COPY-PROC: $copy_src"
                log_info "Linha $lineno: COPY-PROC → '$marg' copiado para build dir"
                COUNT_COPY_PROC=$((COUNT_COPY_PROC + 1))
                ;;

            *)
                abort "Linha $lineno: Marcador MFU desconhecido: '$mtype'"
                ;;
        esac

        return  # marcadores nunca vão para a saída
    fi

    # ------------------------------------------------------------------
    # Dentro de bloco EXEC SQL sendo mockado
    # ------------------------------------------------------------------
    if $IN_EXEC_SQL; then
        SQL_BUFFER+=("$line")
        # Detecta END-EXEC
        local stripped
        stripped=$(echo "$line" | sed 's/^[[:space:]]*//' | tr '[:lower:]' '[:upper:]')
        if echo "$stripped" | grep -qE "^END-EXEC"; then
            IN_EXEC_SQL=false
            # Gera encapsulamento:
            # CALL "NOME" ON EXCEPTION
            #     <bloco SQL original>
            # END-CALL
            echo "${INDENT}CALL \"${SQL_MOCK_ARG}\"" >> "$TMP_FILE"
            echo "${INDENT}    ON EXCEPTION" >> "$TMP_FILE"
            for sql_line in "${SQL_BUFFER[@]}"; do
                echo "    ${sql_line}" >> "$TMP_FILE"
            done
            echo "${INDENT}END-CALL" >> "$TMP_FILE"
            SQL_BUFFER=()
            SQL_MOCK_ARG=""
            COUNT_SQL=$((COUNT_SQL + 1))
        fi
        return
    fi

    # ------------------------------------------------------------------
    # Processamento de marcadores pendentes sobre a próxima linha real
    # ------------------------------------------------------------------
    if [[ -n "$PENDING_MARKER" ]]; then
        local upper_line
        upper_line=$(echo "$line" | sed 's/^[[:space:]]*//' | tr '[:lower:]' '[:upper:]')

        case "$PENDING_MARKER" in

            # ----------------------------------------------------------
            # MOCK-PERFORM: aguarda linha do parágrafo (nome-paragrafo.)
            # ----------------------------------------------------------
            "MOCK-PERFORM")
                # Linha de declaração de parágrafo: Area A (até 11 espaços),
                # nome alfanumérico com hífens, termina com ponto
                if echo "$line" | grep -qE "^[[:space:]]{0,11}[A-Za-z0-9][A-Za-z0-9_-]*[[:space:]]*\."; then
                    # Escreve a linha do parágrafo normalmente
                    echo "$line" >> "$TMP_FILE"
                    # Injeta CALL + IF RETURN-CODE logo após
                    echo "${INDENT}CALL \"${PENDING_ARG}\"" >> "$TMP_FILE"
                    echo "${INDENT}IF RETURN-CODE = 1" >> "$TMP_FILE"
                    echo "${INDENT}    EXIT" >> "$TMP_FILE"
                    echo "${INDENT}END-IF" >> "$TMP_FILE"
                    COUNT_PERFORM=$((COUNT_PERFORM + 1))
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: MOCK-PERFORM esperava declaração de parágrafo, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # MOCK-SQL / MOCK-CURSOR: aguarda EXEC SQL
            # ----------------------------------------------------------
            "MOCK-SQL")
                if echo "$upper_line" | grep -qE "^EXEC[[:space:]]+SQL"; then
                    IN_EXEC_SQL=true
                    SQL_MOCK_ARG="$PENDING_ARG"
                    SQL_BUFFER=("$line")
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: MOCK-SQL esperava EXEC SQL, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # MOCK-CALL: aguarda instrução CALL
            # ----------------------------------------------------------
            "MOCK-CALL")
                if echo "$upper_line" | grep -qE "^CALL[[:space:]]"; then
                    echo "${INDENT}CALL \"${PENDING_ARG}\"" >> "$TMP_FILE"
                    echo "${INDENT}IF RETURN-CODE = 1" >> "$TMP_FILE"
                    echo "${INDENT}    EXIT" >> "$TMP_FILE"
                    echo "${INDENT}END-IF" >> "$TMP_FILE"
                    echo "$line" >> "$TMP_FILE"
                    COUNT_CALL=$((COUNT_CALL + 1))
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: MOCK-CALL esperava instrução CALL, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # MOCK-STOPR: aguarda STOP RUN
            # ----------------------------------------------------------
            "MOCK-STOPR")
                if echo "$upper_line" | grep -qE "^STOP[[:space:]]+RUN"; then
                    # Preserva indentação original
                    local orig_indent
                    orig_indent=$(echo "$line" | sed 's/\(^[[:space:]]*\).*/\1/')
                    echo "${orig_indent}GOBACK" >> "$TMP_FILE"
                    COUNT_STOPR=$((COUNT_STOPR + 1))
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: MOCK-STOPR esperava STOP RUN, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # SEAM: insere CALL antes da próxima instrução real
            # ----------------------------------------------------------
            "SEAM")
                echo "${INDENT}CALL \"${PENDING_ARG}\"" >> "$TMP_FILE"
                echo "$line" >> "$TMP_FILE"
                COUNT_SEAM=$((COUNT_SEAM + 1))
                PENDING_MARKER=""
                PENDING_ARG=""
                return
                ;;

            # ----------------------------------------------------------
            # RECURSIVE: aguarda linha PROGRAM-ID
            # ----------------------------------------------------------
            "RECURSIVE")
                if echo "$upper_line" | grep -qE "^PROGRAM-ID"; then
                    # Remove ponto final se existir, adiciona RECURSIVE.
                    local new_line
                    new_line=$(echo "$line" | sed 's/[[:space:]]*\.[[:space:]]*$/ RECURSIVE./')
                    echo "$new_line" >> "$TMP_FILE"
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: SEAM-RECURSIVE esperava PROGRAM-ID, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # COPY-WS: aguarda WORKING-STORAGE SECTION
            # ----------------------------------------------------------
            "COPY-WS")
                if echo "$upper_line" | grep -qE "^WORKING-STORAGE[[:space:]]+SECTION"; then
                    echo "$line" >> "$TMP_FILE"
                    local copy_name="${PENDING_ARG%.*}"  # remove extensão se houver
                    echo "${INDENT}COPY ${copy_name}." >> "$TMP_FILE"
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: COPY-WS esperava WORKING-STORAGE SECTION, encontrou: '$line'"
                fi
                return
                ;;

            # ----------------------------------------------------------
            # COPY-PROC: aguarda PROCEDURE DIVISION
            # ----------------------------------------------------------
            "COPY-PROC")
                if echo "$upper_line" | grep -qE "^PROCEDURE[[:space:]]+DIVISION"; then
                    echo "$line" >> "$TMP_FILE"
                    local copy_name="${PENDING_ARG%.*}"
                    echo "${INDENT}COPY ${copy_name}." >> "$TMP_FILE"
                    PENDING_MARKER=""
                    PENDING_ARG=""
                else
                    abort "Linha $lineno: COPY-PROC esperava PROCEDURE DIVISION, encontrou: '$line'"
                fi
                return
                ;;
        esac
    fi

    # ------------------------------------------------------------------
    # Linha normal — passa sem alteração
    # ------------------------------------------------------------------
    echo "$line" >> "$TMP_FILE"
}

# ------------------------------------------------------------------
# Lê o arquivo linha a linha (preserva linhas em branco)
# ------------------------------------------------------------------
lineno=0
while IFS= read -r line || [[ -n "$line" ]]; do
    lineno=$((lineno + 1))
    process_line "$line" "$lineno"
done < "$BUILD_FILE"

# Verifica se algum marcador ficou pendente sem consumir
if [[ -n "$PENDING_MARKER" ]]; then
    abort "Marcador '$PENDING_MARKER' encontrado mas não havia instrução alvo após ele (fim do arquivo)."
fi

# Verifica se ainda está dentro de EXEC SQL sem fechar
if $IN_EXEC_SQL; then
    abort "EXEC SQL mockado não foi fechado com END-EXEC antes do fim do arquivo."
fi

# Substitui o build file pelo processado
mv "$TMP_FILE" "$BUILD_FILE" || abort "Falha ao finalizar arquivo processado."

log_ok "Varredura concluída."
log_ok "  MOCK-PERFORM : $COUNT_PERFORM"
log_ok "  MOCK-SQL     : $COUNT_SQL"
log_ok "  MOCK-CURSOR  : $COUNT_CURSOR"
log_ok "  MOCK-CALL    : $COUNT_CALL"
log_ok "  MOCK-STOPR   : $COUNT_STOPR"
log_ok "  SEAM         : $COUNT_SEAM"
log_ok "  SEAM-RECURS. : $COUNT_RECURSIVE"
log_ok "  COPY-WS      : $COUNT_COPY_WS"
log_ok "  COPY-PROC    : $COUNT_COPY_PROC"

# =============================================================================
# PASSO 3 — Chamar script de compilação (se fornecido)
# =============================================================================

if [[ -n "$COMPILE_SCRIPT" ]]; then
    [[ ! -f "$COMPILE_SCRIPT" ]] && abort "Script de compilação não encontrado: $COMPILE_SCRIPT"
    [[ ! -x "$COMPILE_SCRIPT" ]] && chmod +x "$COMPILE_SCRIPT"

    log_info "Chamando script de compilação: $COMPILE_SCRIPT $BUILD_FILE"
    "$COMPILE_SCRIPT" "$BUILD_FILE" || abort "Falha na compilação."
    log_ok "Compilação concluída com sucesso."
else
    log_info "Nenhum script de compilação fornecido. Fonte modificado disponível em: $BUILD_FILE"
fi

log_ok "Pré-compilação MFUnit finalizada. Build dir: $BUILD_DIR"
exit 0
