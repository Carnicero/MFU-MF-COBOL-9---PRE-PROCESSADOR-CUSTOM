      ******************************************************************
      * CALCRED.CBL - Simulador de Calculo de Credito
      * Programa alvo dos testes MFUnit
      * MF COBOL 9 / Oracle SQL
      ******************************************************************
       IDENTIFICATION DIVISION.
      *@>MFU-SEAM-RECURSIVE
       PROGRAM-ID. CALCRED.
       AUTHOR. DESENVOLVIMENTO.

       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       SPECIAL-NAMES.
           DECIMAL-POINT IS COMMA.

       DATA DIVISION.

      ******************************************************************
      * WORKING STORAGE
      * O COPY de WS do harness sera injetado apos esta secao
      ******************************************************************
      *@>MFU-COPY-WS: CALCRED-WS.cpy
       WORKING-STORAGE SECTION.

       01 WS-CLIENTE.
           05 WS-CLI-ID         PIC 9(08)        VALUE ZEROS.
           05 WS-CLI-NOME       PIC X(40)        VALUE SPACES.
           05 WS-CLI-SCORE      PIC 9(03)        VALUE ZEROS.
           05 WS-CLI-LIMITE     PIC 9(10)V99     VALUE ZEROS.
           05 WS-CLI-STATUS     PIC X(01)        VALUE SPACES.
               88 CLI-ATIVO                      VALUE 'A'.
               88 CLI-BLOQUEADO                  VALUE 'B'.
               88 CLI-INATIVO                    VALUE 'I'.

       01 WS-PROPOSTA.
           05 WS-PROP-ID        PIC 9(10)        VALUE ZEROS.
           05 WS-PROP-VALOR     PIC 9(10)V99     VALUE ZEROS.
           05 WS-PROP-PARCELAS  PIC 9(03)        VALUE ZEROS.
           05 WS-PROP-TAXA      PIC 9(03)V9999   VALUE ZEROS.
           05 WS-PROP-STATUS    PIC X(02)        VALUE SPACES.
               88 PROP-APROVADA                  VALUE 'AP'.
               88 PROP-RECUSADA                  VALUE 'RC'.
               88 PROP-ANALISE                   VALUE 'AN'.

       01 WS-CALCULO.
           05 WS-CALC-PARCELA   PIC 9(10)V99     VALUE ZEROS.
           05 WS-CALC-TOTAL     PIC 9(12)V99     VALUE ZEROS.
           05 WS-CALC-JUROS     PIC 9(12)V99     VALUE ZEROS.
           05 WS-CALC-IOF       PIC 9(10)V99     VALUE ZEROS.

       01 WS-CURSOR-CLI.
           05 WS-CUR-CLI-ID     PIC 9(08)        VALUE ZEROS.
           05 WS-CUR-CLI-NOME   PIC X(40)        VALUE SPACES.
           05 WS-CUR-CLI-SCORE  PIC 9(03)        VALUE ZEROS.

       01 WS-FLAGS.
           05 WS-FLG-ENCONTROU  PIC X(01)        VALUE 'N'.
               88 ENCONTROU                      VALUE 'S'.
               88 NAO-ENCONTROU                  VALUE 'N'.
           05 WS-FLG-ERRO       PIC X(01)        VALUE 'N'.
               88 OCORREU-ERRO                   VALUE 'S'.
               88 SEM-ERRO                       VALUE 'N'.

       01 WS-SQLCODE-INTERNO    PIC S9(04)       VALUE ZEROS.
       01 WS-MSG-ERRO           PIC X(80)        VALUE SPACES.
       01 WS-RETORNO            PIC 9(02)        VALUE ZEROS.

      * Constantes de retorno
       78 RC-SUCESSO                             VALUE 0.
       78 RC-CLIENTE-NAO-ENCONTRADO              VALUE 1.
       78 RC-CLIENTE-BLOQUEADO                   VALUE 2.
       78 RC-SCORE-INSUFICIENTE                  VALUE 3.
       78 RC-VALOR-ACIMA-LIMITE                  VALUE 4.
       78 RC-ERRO-SQL                            VALUE 9.

      * Constantes de negocio
       78 SCORE-MINIMO                           VALUE 500.
       78 TAXA-IOF-DIARIO                        VALUE 0,0041.
       78 TAXA-BASE-JUROS                        VALUE 2,99.

       EXEC SQL INCLUDE SQLCA END-EXEC.

      ******************************************************************
      * PROCEDURE DIVISION
      * O COPY de PROC do harness sera injetado apos esta linha
      ******************************************************************
      *@>MFU-COPY-PROC: CALCRED-PROC.cpy
       PROCEDURE DIVISION.

      ******************************************************************
      * PARAGRAFO PRINCIPAL
      ******************************************************************
       0000-PRINCIPAL.
           PERFORM 1000-INICIALIZAR
           PERFORM 2000-BUSCAR-CLIENTE
           IF SEM-ERRO
               PERFORM 3000-VALIDAR-CLIENTE
           END-IF
           IF SEM-ERRO
               PERFORM 4000-CALCULAR-PROPOSTA
           END-IF
           IF SEM-ERRO
               PERFORM 5000-GRAVAR-PROPOSTA
           END-IF
           PERFORM 9000-FINALIZAR
           .

      ******************************************************************
      * 1000 - INICIALIZACAO
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-INICIALIZAR
       1000-INICIALIZAR.
           MOVE ZEROS  TO WS-RETORNO
                          WS-SQLCODE-INTERNO
           MOVE SPACES TO WS-MSG-ERRO
                          WS-FLAGS
           MOVE 'N'    TO WS-FLG-ENCONTROU
                          WS-FLG-ERRO
           .

      ******************************************************************
      * 2000 - BUSCA CLIENTE NO BANCO
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-BUSCAR-CLIENTE
       2000-BUSCAR-CLIENTE.
           PERFORM 2100-EXEC-BUSCA-CLIENTE
           IF WS-SQLCODE-INTERNO = ZEROS
               MOVE 'S' TO WS-FLG-ENCONTROU
           ELSE
               IF WS-SQLCODE-INTERNO = 100
                   MOVE RC-CLIENTE-NAO-ENCONTRADO TO WS-RETORNO
                   MOVE 'Cliente nao encontrado na base'
                       TO WS-MSG-ERRO
               ELSE
                   MOVE RC-ERRO-SQL        TO WS-RETORNO
                   MOVE 'Erro SQL ao buscar cliente'
                       TO WS-MSG-ERRO
                   MOVE 'S'                TO WS-FLG-ERRO
               END-IF
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-EXEC-BUSCA-CLIENTE
       2100-EXEC-BUSCA-CLIENTE.
      *@>MFU-MOCK-SQL: MOCK-SQL-BUSCA-CLI
           EXEC SQL
               SELECT CLI_ID
                     ,CLI_NOME
                     ,CLI_SCORE
                     ,CLI_LIMITE
                     ,CLI_STATUS
               INTO  :WS-CLI-ID
                    ,:WS-CLI-NOME
                    ,:WS-CLI-SCORE
                    ,:WS-CLI-LIMITE
                    ,:WS-CLI-STATUS
               FROM   CLIENTES
               WHERE  CLI_ID = :WS-CLI-ID
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           .

      ******************************************************************
      * 3000 - VALIDACOES DE NEGOCIO
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-VALIDAR-CLIENTE
       3000-VALIDAR-CLIENTE.
           PERFORM 3100-VALIDAR-STATUS
           IF SEM-ERRO
               PERFORM 3200-VALIDAR-SCORE
           END-IF
           IF SEM-ERRO
               PERFORM 3300-VALIDAR-LIMITE
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-VALIDAR-STATUS
       3100-VALIDAR-STATUS.
           IF CLI-BLOQUEADO OR CLI-INATIVO
               MOVE RC-CLIENTE-BLOQUEADO TO WS-RETORNO
               MOVE 'Cliente bloqueado ou inativo' TO WS-MSG-ERRO
               MOVE 'S' TO WS-FLG-ERRO
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-VALIDAR-SCORE
       3200-VALIDAR-SCORE.
           IF WS-CLI-SCORE < SCORE-MINIMO
               MOVE RC-SCORE-INSUFICIENTE TO WS-RETORNO
               MOVE 'Score insuficiente para aprovacao' TO WS-MSG-ERRO
               MOVE 'S' TO WS-FLG-ERRO
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-VALIDAR-LIMITE
       3300-VALIDAR-LIMITE.
           IF WS-PROP-VALOR > WS-CLI-LIMITE
               MOVE RC-VALOR-ACIMA-LIMITE TO WS-RETORNO
               MOVE 'Valor acima do limite disponivel' TO WS-MSG-ERRO
               MOVE 'S' TO WS-FLG-ERRO
           END-IF
           .

      ******************************************************************
      * 4000 - CALCULO DA PROPOSTA
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-CALCULAR-PROPOSTA
       4000-CALCULAR-PROPOSTA.
           PERFORM 4100-CALCULAR-TAXA
           PERFORM 4200-CALCULAR-PARCELA
           PERFORM 4300-CALCULAR-IOF
           .

      *@>MFU-MOCK-PERFORM: MOCK-CALCULAR-TAXA
       4100-CALCULAR-TAXA.
      *@>MFU-SEAM: SEAM-ANTES-TAXA
           MOVE TAXA-BASE-JUROS TO WS-PROP-TAXA
           IF WS-CLI-SCORE > 750
               COMPUTE WS-PROP-TAXA = WS-PROP-TAXA - 0,5000
           END-IF
           IF WS-CLI-SCORE > 900
               COMPUTE WS-PROP-TAXA = WS-PROP-TAXA - 0,5000
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-CALCULAR-PARCELA
       4200-CALCULAR-PARCELA.
           COMPUTE WS-CALC-PARCELA ROUNDED =
               WS-PROP-VALOR *
               (WS-PROP-TAXA / 100) /
               (1 - (1 + WS-PROP-TAXA / 100) **
                    (-WS-PROP-PARCELAS))
           COMPUTE WS-CALC-TOTAL ROUNDED =
               WS-CALC-PARCELA * WS-PROP-PARCELAS
           COMPUTE WS-CALC-JUROS ROUNDED =
               WS-CALC-TOTAL - WS-PROP-VALOR
           .

      *@>MFU-MOCK-PERFORM: MOCK-CALCULAR-IOF
       4300-CALCULAR-IOF.
           COMPUTE WS-CALC-IOF ROUNDED =
               WS-PROP-VALOR *
               TAXA-IOF-DIARIO *
               WS-PROP-PARCELAS * 30
           .

      ******************************************************************
      * 5000 - GRAVACAO DA PROPOSTA
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-GRAVAR-PROPOSTA
       5000-GRAVAR-PROPOSTA.
           PERFORM 5100-EXEC-INSERT-PROPOSTA
           IF WS-SQLCODE-INTERNO NOT = ZEROS
               MOVE RC-ERRO-SQL TO WS-RETORNO
               MOVE 'Erro SQL ao gravar proposta' TO WS-MSG-ERRO
               MOVE 'S' TO WS-FLG-ERRO
           ELSE
               PERFORM 5200-EXEC-COMMIT
               MOVE 'AP' TO WS-PROP-STATUS
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-EXEC-INSERT-PROPOSTA
       5100-EXEC-INSERT-PROPOSTA.
      *@>MFU-MOCK-SQL: MOCK-SQL-INSERT-PROP
           EXEC SQL
               INSERT INTO PROPOSTAS (
                   PROP_ID
                  ,PROP_CLI_ID
                  ,PROP_VALOR
                  ,PROP_PARCELAS
                  ,PROP_TAXA
                  ,PROP_VLR_PARCELA
                  ,PROP_VLR_TOTAL
                  ,PROP_VLR_JUROS
                  ,PROP_VLR_IOF
                  ,PROP_STATUS
                  ,PROP_DT_CRIACAO
               ) VALUES (
                   SEQ_PROPOSTAS.NEXTVAL
                  ,:WS-CLI-ID
                  ,:WS-PROP-VALOR
                  ,:WS-PROP-PARCELAS
                  ,:WS-PROP-TAXA
                  ,:WS-CALC-PARCELA
                  ,:WS-CALC-TOTAL
                  ,:WS-CALC-JUROS
                  ,:WS-CALC-IOF
                  ,'AN'
                  ,SYSDATE
               )
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           .

      *@>MFU-MOCK-PERFORM: MOCK-EXEC-COMMIT
       5200-EXEC-COMMIT.
      *@>MFU-MOCK-SQL: MOCK-SQL-COMMIT
           EXEC SQL
               COMMIT
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           .

      ******************************************************************
      * 6000 - PROCESSAMENTO EM LOTE (demonstra cursores)
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-PROCESSAR-LOTE
       6000-PROCESSAR-LOTE.
           PERFORM 6100-ABRIR-CURSOR
           IF SEM-ERRO
               PERFORM 6200-PROCESSAR-REGISTROS
                   UNTIL NAO-ENCONTROU OR OCORREU-ERRO
               PERFORM 6300-FECHAR-CURSOR
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-ABRIR-CURSOR
       6100-ABRIR-CURSOR.
      *@>MFU-MOCK-CURSOR: MOCK-CUR-OPEN-CLI
           EXEC SQL
               OPEN CUR_CLIENTES
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           IF WS-SQLCODE-INTERNO NOT = ZEROS
               MOVE 'S' TO WS-FLG-ERRO
               MOVE 'Erro ao abrir cursor de clientes' TO WS-MSG-ERRO
           END-IF
           .

      *@>MFU-MOCK-PERFORM: MOCK-PROCESSAR-REGISTROS
       6200-PROCESSAR-REGISTROS.
      *@>MFU-MOCK-CURSOR: MOCK-CUR-FETCH-CLI
           EXEC SQL
               FETCH CUR_CLIENTES
               INTO :WS-CUR-CLI-ID
                   ,:WS-CUR-CLI-NOME
                   ,:WS-CUR-CLI-SCORE
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           EVALUATE WS-SQLCODE-INTERNO
               WHEN 0
                   MOVE 'S' TO WS-FLG-ENCONTROU
               WHEN 100
                   MOVE 'N' TO WS-FLG-ENCONTROU
               WHEN OTHER
                   MOVE 'N' TO WS-FLG-ENCONTROU
                   MOVE 'S' TO WS-FLG-ERRO
                   MOVE 'Erro no FETCH do cursor' TO WS-MSG-ERRO
           END-EVALUATE
           .

      *@>MFU-MOCK-PERFORM: MOCK-FECHAR-CURSOR
       6300-FECHAR-CURSOR.
      *@>MFU-MOCK-CURSOR: MOCK-CUR-CLOSE-CLI
           EXEC SQL
               CLOSE CUR_CLIENTES
           END-EXEC
           MOVE SQLCODE TO WS-SQLCODE-INTERNO
           IF WS-SQLCODE-INTERNO NOT = ZEROS
               MOVE 'S' TO WS-FLG-ERRO
               MOVE 'Erro ao fechar cursor' TO WS-MSG-ERRO
           END-IF
           .

      ******************************************************************
      * 7000 - SUBPROGRAMA EXTERNO (demonstra MOCK-CALL)
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-NOTIFICAR
       7000-NOTIFICAR-RESULTADO.
      *@>MFU-MOCK-CALL: MOCK-CALL-NOTIFICA
           CALL "NOTIFICA" USING WS-PROP-ID
                                 WS-PROP-STATUS
                                 WS-CLI-NOME
           .

      ******************************************************************
      * 9000 - FINALIZACAO
      ******************************************************************
      *@>MFU-MOCK-PERFORM: MOCK-FINALIZAR
       9000-FINALIZAR.
           MOVE WS-RETORNO TO RETURN-CODE
      *@>MFU-MOCK-STOPR
           STOP RUN
           .
