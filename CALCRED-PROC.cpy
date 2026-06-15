      ******************************************************************
      * CALCRED-PROC.CPY
      * COPY de Procedure Division injetado pelo pre-processador MFUnit
      * Contem: implementacoes dos mocks + casos de teste MFUnit
      ******************************************************************

      ******************************************************************
      * PONTO DE ENTRADA DOS TESTES (MFUnit chama este paragrafo)
      ******************************************************************
       MFU-ENTRY.
           PERFORM MFU-INIT-SUITE
           PERFORM MFU-TC-001-INICIALIZAR
           PERFORM MFU-TC-002-CLIENTE-ENCONTRADO
           PERFORM MFU-TC-003-CLIENTE-NAO-ENCONTRADO
           PERFORM MFU-TC-004-CLIENTE-BLOQUEADO
           PERFORM MFU-TC-005-SCORE-INSUFICIENTE
           PERFORM MFU-TC-006-VALOR-ACIMA-LIMITE
           PERFORM MFU-TC-007-CALCULO-TAXA-SCORE-BAIXO
           PERFORM MFU-TC-008-CALCULO-TAXA-SCORE-ALTO
           PERFORM MFU-TC-009-CALCULO-PARCELA
           PERFORM MFU-TC-010-CALCULO-IOF
           PERFORM MFU-TC-011-GRAVAR-PROPOSTA-OK
           PERFORM MFU-TC-012-GRAVAR-PROPOSTA-ERRO-SQL
           PERFORM MFU-TC-013-CURSOR-FETCH-REGISTROS
           PERFORM MFU-TC-014-MOCK-CALL-NOTIFICA
           PERFORM MFU-TC-015-SEAM-TAXA-FORCADA
           PERFORM MFU-TC-016-STOP-RUN-VIRA-GOBACK
           PERFORM MFU-PRINT-RESULTADO
           GOBACK
           .

      ******************************************************************
      * INICIALIZACAO DA SUITE
      ******************************************************************
       MFU-INIT-SUITE.
           MOVE ZEROS  TO MFU-TOTAL-OK
                          MFU-TOTAL-FAIL
           MOVE SPACES TO MFU-TC-NOME
                          MFU-TC-MSG
           MOVE ZEROS  TO MFU-CALL-COUNT
           DISPLAY '=================================================='
           DISPLAY ' SUITE: CALCRED - Calculo de Credito'
           DISPLAY '=================================================='
           .

      ******************************************************************
      * HELPERS DE ASSERT
      ******************************************************************
       MFU-ASSERT-IGUAL-NUM.
      *    Chamado via SEAM: compara WS-ASSERT-ESP e WS-ASSERT-OBT
      *    (variaveis definidas no caso de teste antes do PERFORM)
           CONTINUE
           .

       MFU-ASSERT-OK.
           MOVE 'S' TO MFU-TC-PASSOU
           ADD 1 TO MFU-TOTAL-OK
           DISPLAY '  [OK]  ' MFU-TC-NOME
           .

       MFU-ASSERT-FAIL.
           MOVE 'N' TO MFU-TC-PASSOU
           ADD 1 TO MFU-TOTAL-FAIL
           DISPLAY '  [FAIL] ' MFU-TC-NOME
           DISPLAY '         ' MFU-TC-MSG
           .

       MFU-RESET-MOCKS.
           MOVE 'N' TO MFU-MOCK-INICIALIZAR
                       MFU-MOCK-BUSCAR-CLI
                       MFU-MOCK-BUSCAR-CLI-SQL
                       MFU-MOCK-VALID-STATUS
                       MFU-MOCK-VALID-SCORE
                       MFU-MOCK-VALID-LIMITE
                       MFU-MOCK-CALC-TAXA
                       MFU-MOCK-CALC-PARCELA
                       MFU-MOCK-CALC-IOF
                       MFU-MOCK-INSERT
                       MFU-MOCK-COMMIT
                       MFU-MOCK-CUR-OPEN
                       MFU-MOCK-CUR-FETCH
                       MFU-MOCK-CUR-CLOSE
                       MFU-MOCK-NOTIFICA
                       MFU-SEAM-TAXA-USAR-FORCADA
           MOVE ZEROS  TO MFU-CALL-COUNT
                          MFU-STUB-SQLCODE
                          MFU-STB-CUR-QTD
                          MFU-STB-CUR-POS
           MOVE SPACES TO MFU-STUB-CLIENTE
           MOVE ZEROS  TO WS-CLIENTE
                          WS-PROPOSTA
                          WS-CALCULO
                          WS-FLAGS
                          WS-RETORNO
                          WS-SQLCODE-INTERNO
           MOVE 'N'    TO WS-FLG-ENCONTROU
                          WS-FLG-ERRO
           .

      ******************************************************************
      * TC-001: INICIALIZAR limpa variaveis corretamente
      ******************************************************************
       MFU-TC-001-INICIALIZAR.
           MOVE 'TC-001: INICIALIZAR limpa variaveis' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
      *    Suja as variaveis intencionalmente
           MOVE 99      TO WS-RETORNO
           MOVE 'S'     TO WS-FLG-ERRO
           MOVE -1      TO WS-SQLCODE-INTERNO
           MOVE 'LIXO'  TO WS-MSG-ERRO
      *    Chama inicializar SEM mock (execucao real)
           PERFORM 1000-INICIALIZAR
      *    Verifica resultado
           IF WS-RETORNO = ZEROS
           AND WS-FLG-ERRO = 'N'
           AND WS-SQLCODE-INTERNO = ZEROS
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Variaveis nao foram limpas corretamente'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-002: BUSCAR-CLIENTE - cliente encontrado via mock SQL
      ******************************************************************
       MFU-TC-002-CLIENTE-ENCONTRADO.
           MOVE 'TC-002: Busca cliente - encontrado' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
      *    Configura stub do cliente
           MOVE 12345678  TO WS-CLI-ID
           MOVE 12345678  TO MFU-STB-CLI-ID
           MOVE 'JOAO DA SILVA' TO MFU-STB-CLI-NOME
           MOVE 750       TO MFU-STB-CLI-SCORE
           MOVE 10000,00  TO MFU-STB-CLI-LIMITE
           MOVE 'A'       TO MFU-STB-CLI-STATUS
           MOVE 0         TO MFU-STUB-SQLCODE
      *    Ativa mock do SQL (nao do PERFORM inteiro)
           MOVE 'S'       TO MFU-MOCK-BUSCAR-CLI-SQL
      *    Executa
           PERFORM 2000-BUSCAR-CLIENTE
      *    Verifica
           IF ENCONTROU
           AND WS-CLI-NOME = 'JOAO DA SILVA           '
           AND WS-RETORNO = RC-SUCESSO
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Cliente nao foi carregado corretamente'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-003: BUSCAR-CLIENTE - cliente nao encontrado (SQLCODE 100)
      ******************************************************************
       MFU-TC-003-CLIENTE-NAO-ENCONTRADO.
           MOVE 'TC-003: Busca cliente - nao encontrado' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 100       TO MFU-STUB-SQLCODE
           MOVE 'S'       TO MFU-MOCK-BUSCAR-CLI-SQL
           PERFORM 2000-BUSCAR-CLIENTE
           IF WS-RETORNO = RC-CLIENTE-NAO-ENCONTRADO
           AND NAO-ENCONTROU
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Retorno incorreto para cliente nao encontrado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-004: VALIDAR-CLIENTE - cliente bloqueado
      ******************************************************************
       MFU-TC-004-CLIENTE-BLOQUEADO.
           MOVE 'TC-004: Validacao - cliente bloqueado' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 'B' TO WS-CLI-STATUS
           PERFORM 3100-VALIDAR-STATUS
           IF WS-RETORNO = RC-CLIENTE-BLOQUEADO
           AND OCORREU-ERRO
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Bloqueio de cliente nao detectado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-005: VALIDAR-SCORE - score abaixo do minimo
      ******************************************************************
       MFU-TC-005-SCORE-INSUFICIENTE.
           MOVE 'TC-005: Validacao - score insuficiente' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 499 TO WS-CLI-SCORE
           PERFORM 3200-VALIDAR-SCORE
           IF WS-RETORNO = RC-SCORE-INSUFICIENTE
           AND OCORREU-ERRO
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Score insuficiente nao detectado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-006: VALIDAR-LIMITE - valor acima do limite
      ******************************************************************
       MFU-TC-006-VALOR-ACIMA-LIMITE.
           MOVE 'TC-006: Validacao - valor acima do limite'
               TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 5000,00   TO WS-CLI-LIMITE
           MOVE 10000,00  TO WS-PROP-VALOR
           PERFORM 3300-VALIDAR-LIMITE
           IF WS-RETORNO = RC-VALOR-ACIMA-LIMITE
           AND OCORREU-ERRO
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Limite excedido nao detectado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-007: CALCULAR-TAXA - score baixo (taxa base)
      ******************************************************************
       MFU-TC-007-CALCULO-TAXA-SCORE-BAIXO.
           MOVE 'TC-007: Calculo taxa - score baixo (2,99%)'
               TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 600 TO WS-CLI-SCORE
           PERFORM 4100-CALCULAR-TAXA
           IF WS-PROP-TAXA = 2,9900
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Taxa calculada incorretamente para score baixo'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-008: CALCULAR-TAXA - score alto (com descontos)
      ******************************************************************
       MFU-TC-008-CALCULO-TAXA-SCORE-ALTO.
           MOVE 'TC-008: Calculo taxa - score > 900 (1,99%)'
               TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 950 TO WS-CLI-SCORE
           PERFORM 4100-CALCULAR-TAXA
           IF WS-PROP-TAXA = 1,9900
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Taxa calculada incorretamente para score alto: '
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-009: CALCULAR-PARCELA - formula Price
      ******************************************************************
       MFU-TC-009-CALCULO-PARCELA.
           MOVE 'TC-009: Calculo parcela - formula Price'
               TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 1200,00 TO WS-PROP-VALOR
           MOVE 12      TO WS-PROP-PARCELAS
           MOVE 2,9900  TO WS-PROP-TAXA
           PERFORM 4200-CALCULAR-PARCELA
      *    R$1200 em 12x a 2,99% am ~ R$120,35/parcela
           IF WS-CALC-PARCELA >= 118,00
           AND WS-CALC-PARCELA <= 123,00
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Parcela fora da faixa esperada'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-010: CALCULAR-IOF
      ******************************************************************
       MFU-TC-010-CALCULO-IOF.
           MOVE 'TC-010: Calculo IOF' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 1000,00 TO WS-PROP-VALOR
           MOVE 6       TO WS-PROP-PARCELAS
           PERFORM 4300-CALCULAR-IOF
      *    1000 * 0,0041 * 6 * 30 = 73,80
           IF WS-CALC-IOF >= 73,00
           AND WS-CALC-IOF <= 75,00
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'IOF calculado incorretamente'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-011: GRAVAR-PROPOSTA - sucesso (mock SQL retorna 0)
      ******************************************************************
       MFU-TC-011-GRAVAR-PROPOSTA-OK.
           MOVE 'TC-011: Gravar proposta - sucesso' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 0   TO MFU-STUB-SQLCODE
           MOVE 'S' TO MFU-MOCK-INSERT
           MOVE 'S' TO MFU-MOCK-COMMIT
           PERFORM 5000-GRAVAR-PROPOSTA
           IF WS-RETORNO = RC-SUCESSO
           AND SEM-ERRO
           AND MFU-CNT-INSERT = 1
           AND MFU-CNT-COMMIT = 1
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Gravacao nao ocorreu conforme esperado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-012: GRAVAR-PROPOSTA - erro SQL no INSERT
      ******************************************************************
       MFU-TC-012-GRAVAR-PROPOSTA-ERRO-SQL.
           MOVE 'TC-012: Gravar proposta - erro SQL' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE -1  TO MFU-STUB-SQLCODE
           MOVE 'S' TO MFU-MOCK-INSERT
           PERFORM 5000-GRAVAR-PROPOSTA
           IF WS-RETORNO = RC-ERRO-SQL
           AND OCORREU-ERRO
           AND MFU-CNT-COMMIT = 0
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Erro SQL nao tratado corretamente no INSERT'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-013: CURSOR - processa 3 registros e para no fim
      ******************************************************************
       MFU-TC-013-CURSOR-FETCH-REGISTROS.
           MOVE 'TC-013: Cursor - fetch de 3 registros' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
      *    Configura 3 registros no stub do cursor
           MOVE 3     TO MFU-STB-CUR-QTD
           MOVE 0     TO MFU-STB-CUR-POS
           MOVE 1001  TO MFU-STB-CUR-ID(1)
           MOVE 'CLIENTE A' TO MFU-STB-CUR-NOME(1)
           MOVE 600   TO MFU-STB-CUR-SCORE(1)
           MOVE 1002  TO MFU-STB-CUR-ID(2)
           MOVE 'CLIENTE B' TO MFU-STB-CUR-NOME(2)
           MOVE 700   TO MFU-STB-CUR-SCORE(2)
           MOVE 1003  TO MFU-STB-CUR-ID(3)
           MOVE 'CLIENTE C' TO MFU-STB-CUR-NOME(3)
           MOVE 800   TO MFU-STB-CUR-SCORE(3)
           MOVE 'S'   TO MFU-MOCK-CUR-OPEN
                         MFU-MOCK-CUR-FETCH
                         MFU-MOCK-CUR-CLOSE
           PERFORM 6000-PROCESSAR-LOTE
           IF MFU-CNT-CUR-FETCH = 4
           AND SEM-ERRO
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'Cursor nao processou os registros esperados'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-014: MOCK-CALL - notifica interceptado
      ******************************************************************
       MFU-TC-014-MOCK-CALL-NOTIFICA.
           MOVE 'TC-014: MOCK-CALL - NOTIFICA interceptado'
               TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 'S' TO MFU-MOCK-NOTIFICA
           PERFORM 7000-NOTIFICAR-RESULTADO
           IF MFU-CNT-NOTIFICA = 1
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'CALL NOTIFICA nao foi interceptado'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-015: SEAM - forcando taxa via SEAM antes do calculo
      ******************************************************************
       MFU-TC-015-SEAM-TAXA-FORCADA.
           MOVE 'TC-015: SEAM - taxa forcada via seam' TO MFU-TC-NOME
           PERFORM MFU-RESET-MOCKS
           MOVE 850       TO WS-CLI-SCORE
           MOVE 1,5000    TO MFU-SEAM-TAXA-FORCADA
           MOVE 'S'       TO MFU-SEAM-TAXA-USAR-FORCADA
           PERFORM 4100-CALCULAR-TAXA
           IF WS-PROP-TAXA = 1,5000
               PERFORM MFU-ASSERT-OK
           ELSE
               MOVE 'SEAM nao forcou a taxa corretamente'
                   TO MFU-TC-MSG
               PERFORM MFU-ASSERT-FAIL
           END-IF
           .

      ******************************************************************
      * TC-016: STOP RUN substituido por GOBACK (programa nao encerra)
      ******************************************************************
       MFU-TC-016-STOP-RUN-VIRA-GOBACK.
           MOVE 'TC-016: STOP RUN substituido por GOBACK'
               TO MFU-TC-NOME
      *    Configura mocks para simular fluxo completo sem DB
           PERFORM MFU-RESET-MOCKS
           MOVE 'S' TO MFU-MOCK-BUSCAR-CLI-SQL
                       MFU-MOCK-INSERT
                       MFU-MOCK-COMMIT
           MOVE 12345678  TO WS-CLI-ID
                             MFU-STB-CLI-ID
           MOVE 'TESTE'   TO MFU-STB-CLI-NOME
           MOVE 800       TO MFU-STB-CLI-SCORE
           MOVE 50000,00  TO MFU-STB-CLI-LIMITE
           MOVE 'A'       TO MFU-STB-CLI-STATUS
           MOVE 0         TO MFU-STUB-SQLCODE
           MOVE 10000,00  TO WS-PROP-VALOR
           MOVE 12        TO WS-PROP-PARCELAS
      *    Se STOP RUN nao virou GOBACK, o programa encerraria aqui
      *    e o assert abaixo nunca seria alcancado
           PERFORM 0000-PRINCIPAL
           MOVE 'S' TO MFU-TC-PASSOU
           PERFORM MFU-ASSERT-OK
           .

      ******************************************************************
      * RESULTADO FINAL
      ******************************************************************
       MFU-PRINT-RESULTADO.
           DISPLAY ' '
           DISPLAY '=================================================='
           DISPLAY ' RESULTADO FINAL'
           DISPLAY '  Passou : ' MFU-TOTAL-OK
           DISPLAY '  Falhou : ' MFU-TOTAL-FAIL
           DISPLAY '=================================================='
           .

      ******************************************************************
      ******************************************************************
      * IMPLEMENTACOES DOS MOCKS
      * Estes paragrafos sao chamados pelos CALL gerados pelo
      * pre-processador. Cada um verifica se o mock esta ativo e
      * decide o comportamento.
      ******************************************************************
      ******************************************************************

      ******************************************************************
      * MOCK: MOCK-INICIALIZAR
      * Intercepta 1000-INICIALIZAR
      ******************************************************************
       MOCK-INICIALIZAR.
           IF MOCK-INICIALIZAR-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-BUSCAR-CLIENTE
      * Intercepta 2000-BUSCAR-CLIENTE inteiro
      ******************************************************************
       MOCK-BUSCAR-CLIENTE.
           IF MOCK-BUSCAR-CLI-ATIVO
               MOVE MFU-STB-CLI-ID     TO WS-CLI-ID
               MOVE MFU-STB-CLI-NOME   TO WS-CLI-NOME
               MOVE MFU-STB-CLI-SCORE  TO WS-CLI-SCORE
               MOVE MFU-STB-CLI-LIMITE TO WS-CLI-LIMITE
               MOVE MFU-STB-CLI-STATUS TO WS-CLI-STATUS
               MOVE 'S' TO WS-FLG-ENCONTROU
               MOVE 0   TO RETURN-CODE
           ELSE
               MOVE 1   TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-SQL-BUSCA-CLI
      * Intercepta o EXEC SQL SELECT de cliente
      ******************************************************************
       MOCK-SQL-BUSCA-CLI.
           ADD 1 TO MFU-CNT-BUSCA-CLI-SQL
           IF MOCK-SQL-BUSCA-ATIVO
               MOVE MFU-STB-CLI-ID     TO WS-CLI-ID
               MOVE MFU-STB-CLI-NOME   TO WS-CLI-NOME
               MOVE MFU-STB-CLI-SCORE  TO WS-CLI-SCORE
               MOVE MFU-STB-CLI-LIMITE TO WS-CLI-LIMITE
               MOVE MFU-STB-CLI-STATUS TO WS-CLI-STATUS
               MOVE MFU-STUB-SQLCODE   TO SQLCODE
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-EXEC-BUSCA-CLIENTE
      * Intercepta o paragrafo 2100-EXEC-BUSCA-CLIENTE
      ******************************************************************
       MOCK-EXEC-BUSCA-CLIENTE.
           IF MOCK-BUSCAR-CLI-ATIVO
               MOVE MFU-STUB-SQLCODE TO WS-SQLCODE-INTERNO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-VALIDAR-CLIENTE / STATUS / SCORE / LIMITE
      ******************************************************************
       MOCK-VALIDAR-CLIENTE.
           IF MOCK-VALID-STATUS-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

       MOCK-VALIDAR-STATUS.
           IF MOCK-VALID-STATUS-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

       MOCK-VALIDAR-SCORE.
           IF MOCK-VALID-SCORE-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

       MOCK-VALIDAR-LIMITE.
           IF MOCK-VALID-LIMITE-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CALCULAR-TAXA (com SEAM de taxa forcada)
      ******************************************************************
       MOCK-CALCULAR-TAXA.
           IF MOCK-CALC-TAXA-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * SEAM: SEAM-ANTES-TAXA
      * Chamado antes do calculo real de taxa em 4100
      * Se USAR-TAXA-FORCADA, substitui o resultado e sinaliza skip
      ******************************************************************
       SEAM-ANTES-TAXA.
           IF USAR-TAXA-FORCADA
               MOVE MFU-SEAM-TAXA-FORCADA TO WS-PROP-TAXA
               MOVE 1 TO RETURN-CODE
           ELSE
               MOVE 0 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CALCULAR-PARCELA / IOF
      ******************************************************************
       MOCK-CALCULAR-PARCELA.
           IF MOCK-CALC-PARCELA-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

       MOCK-CALCULAR-IOF.
           IF MOCK-CALC-IOF-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CALCULAR-PROPOSTA
      ******************************************************************
       MOCK-CALCULAR-PROPOSTA.
           MOVE 1 TO RETURN-CODE
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-GRAVAR-PROPOSTA
      ******************************************************************
       MOCK-GRAVAR-PROPOSTA.
           IF MOCK-INSERT-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-SQL-INSERT-PROP
      * Intercepta EXEC SQL INSERT
      ******************************************************************
       MOCK-SQL-INSERT-PROP.
           ADD 1 TO MFU-CNT-INSERT
           IF MOCK-INSERT-ATIVO
               MOVE MFU-STUB-SQLCODE TO SQLCODE
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-EXEC-INSERT-PROPOSTA
      ******************************************************************
       MOCK-EXEC-INSERT-PROPOSTA.
           IF MOCK-INSERT-ATIVO
               ADD 1 TO MFU-CNT-INSERT
               MOVE MFU-STUB-SQLCODE TO WS-SQLCODE-INTERNO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-SQL-COMMIT
      ******************************************************************
       MOCK-SQL-COMMIT.
           ADD 1 TO MFU-CNT-COMMIT
           IF MOCK-COMMIT-ATIVO
               MOVE 0 TO SQLCODE
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-EXEC-COMMIT
      ******************************************************************
       MOCK-EXEC-COMMIT.
           IF MOCK-COMMIT-ATIVO
               ADD 1 TO MFU-CNT-COMMIT
               MOVE 0 TO WS-SQLCODE-INTERNO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-PROCESSAR-LOTE
      ******************************************************************
       MOCK-PROCESSAR-LOTE.
           MOVE 1 TO RETURN-CODE
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-ABRIR-CURSOR
      * Intercepta 6100-ABRIR-CURSOR
      ******************************************************************
       MOCK-ABRIR-CURSOR.
           IF MOCK-CUR-OPEN-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CUR-OPEN-CLI
      * Intercepta EXEC SQL OPEN CUR_CLIENTES
      ******************************************************************
       MOCK-CUR-OPEN-CLI.
           IF MOCK-CUR-OPEN-ATIVO
               MOVE 0 TO SQLCODE
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-PROCESSAR-REGISTROS
      * Intercepta 6200-PROCESSAR-REGISTROS
      ******************************************************************
       MOCK-PROCESSAR-REGISTROS.
           IF MOCK-CUR-FETCH-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CUR-FETCH-CLI
      * Intercepta EXEC SQL FETCH CUR_CLIENTES
      * Simula leitura sequencial dos registros do stub
      ******************************************************************
       MOCK-CUR-FETCH-CLI.
           ADD 1 TO MFU-CNT-CUR-FETCH
           IF MOCK-CUR-FETCH-ATIVO
               ADD 1 TO MFU-STB-CUR-POS
               IF MFU-STB-CUR-POS > MFU-STB-CUR-QTD
      *            Fim dos registros: SQLCODE 100
                   MOVE 100 TO SQLCODE
               ELSE
                   MOVE MFU-STB-CUR-ID(MFU-STB-CUR-POS)
                       TO WS-CUR-CLI-ID
                   MOVE MFU-STB-CUR-NOME(MFU-STB-CUR-POS)
                       TO WS-CUR-CLI-NOME
                   MOVE MFU-STB-CUR-SCORE(MFU-STB-CUR-POS)
                       TO WS-CUR-CLI-SCORE
                   MOVE 0 TO SQLCODE
               END-IF
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-FECHAR-CURSOR
      ******************************************************************
       MOCK-FECHAR-CURSOR.
           IF MOCK-CUR-CLOSE-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CUR-CLOSE-CLI
      * Intercepta EXEC SQL CLOSE CUR_CLIENTES
      ******************************************************************
       MOCK-CUR-CLOSE-CLI.
           IF MOCK-CUR-CLOSE-ATIVO
               MOVE 0 TO SQLCODE
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-NOTIFICAR
      * Intercepta 7000-NOTIFICAR-RESULTADO
      ******************************************************************
       MOCK-NOTIFICAR.
           IF MOCK-NOTIFICA-ATIVO
               ADD 1 TO MFU-CNT-NOTIFICA
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-CALL-NOTIFICA
      * Intercepta o CALL "NOTIFICA" dentro de 7000
      ******************************************************************
       MOCK-CALL-NOTIFICA.
           ADD 1 TO MFU-CNT-NOTIFICA
           IF MOCK-NOTIFICA-ATIVO
               MOVE 0 TO RETURN-CODE
           ELSE
               MOVE 1 TO RETURN-CODE
           END-IF
           GOBACK
           .

      ******************************************************************
      * MOCK: MOCK-FINALIZAR
      * Intercepta 9000-FINALIZAR para evitar GOBACK prematuro
      ******************************************************************
       MOCK-FINALIZAR.
           MOVE 1 TO RETURN-CODE
           GOBACK
           .
