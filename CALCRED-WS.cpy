      ******************************************************************
      * CALCRED-WS.CPY
      * COPY de Working Storage injetado pelo pre-processador MFUnit
      * Contem variaveis de suporte aos testes
      ******************************************************************

      *--- Variaveis de controle MFUnit ---
       01 MFU-TEST-CTL.
           05 MFU-TC-NOME       PIC X(60)        VALUE SPACES.
           05 MFU-TC-PASSOU     PIC X(01)        VALUE 'N'.
               88 TC-PASSOU                      VALUE 'S'.
               88 TC-FALHOU                      VALUE 'N'.
           05 MFU-TC-MSG        PIC X(120)       VALUE SPACES.
           05 MFU-TOTAL-OK      PIC 9(04)        VALUE ZEROS.
           05 MFU-TOTAL-FAIL    PIC 9(04)        VALUE ZEROS.

      *--- Flags de controle dos mocks ---
       01 MFU-MOCK-CTL.
      *    Inicializar
           05 MFU-MOCK-INICIALIZAR    PIC X(01) VALUE 'N'.
               88 MOCK-INICIALIZAR-ATIVO         VALUE 'S'.
      *    Buscar cliente
           05 MFU-MOCK-BUSCAR-CLI     PIC X(01) VALUE 'N'.
               88 MOCK-BUSCAR-CLI-ATIVO          VALUE 'S'.
           05 MFU-MOCK-BUSCAR-CLI-SQL PIC X(01) VALUE 'N'.
               88 MOCK-SQL-BUSCA-ATIVO           VALUE 'S'.
      *    Validacoes
           05 MFU-MOCK-VALID-STATUS   PIC X(01) VALUE 'N'.
               88 MOCK-VALID-STATUS-ATIVO        VALUE 'S'.
           05 MFU-MOCK-VALID-SCORE    PIC X(01) VALUE 'N'.
               88 MOCK-VALID-SCORE-ATIVO         VALUE 'S'.
           05 MFU-MOCK-VALID-LIMITE   PIC X(01) VALUE 'N'.
               88 MOCK-VALID-LIMITE-ATIVO        VALUE 'S'.
      *    Calculo
           05 MFU-MOCK-CALC-TAXA      PIC X(01) VALUE 'N'.
               88 MOCK-CALC-TAXA-ATIVO           VALUE 'S'.
           05 MFU-MOCK-CALC-PARCELA   PIC X(01) VALUE 'N'.
               88 MOCK-CALC-PARCELA-ATIVO        VALUE 'S'.
           05 MFU-MOCK-CALC-IOF       PIC X(01) VALUE 'N'.
               88 MOCK-CALC-IOF-ATIVO            VALUE 'S'.
      *    Gravacao
           05 MFU-MOCK-INSERT         PIC X(01) VALUE 'N'.
               88 MOCK-INSERT-ATIVO              VALUE 'S'.
           05 MFU-MOCK-COMMIT         PIC X(01) VALUE 'N'.
               88 MOCK-COMMIT-ATIVO              VALUE 'S'.
      *    Cursor
           05 MFU-MOCK-CUR-OPEN       PIC X(01) VALUE 'N'.
               88 MOCK-CUR-OPEN-ATIVO            VALUE 'S'.
           05 MFU-MOCK-CUR-FETCH      PIC X(01) VALUE 'N'.
               88 MOCK-CUR-FETCH-ATIVO           VALUE 'S'.
           05 MFU-MOCK-CUR-CLOSE      PIC X(01) VALUE 'N'.
               88 MOCK-CUR-CLOSE-ATIVO           VALUE 'S'.
      *    Notificacao
           05 MFU-MOCK-NOTIFICA       PIC X(01) VALUE 'N'.
               88 MOCK-NOTIFICA-ATIVO            VALUE 'S'.

      *--- Contadores de chamada (para verificar quantas vezes foi chamado) ---
       01 MFU-CALL-COUNT.
           05 MFU-CNT-BUSCA-CLI-SQL   PIC 9(04) VALUE ZEROS.
           05 MFU-CNT-INSERT          PIC 9(04) VALUE ZEROS.
           05 MFU-CNT-COMMIT          PIC 9(04) VALUE ZEROS.
           05 MFU-CNT-CUR-FETCH       PIC 9(04) VALUE ZEROS.
           05 MFU-CNT-NOTIFICA        PIC 9(04) VALUE ZEROS.

      *--- Dados pre-configurados para retorno dos mocks ---
       01 MFU-STUB-CLIENTE.
           05 MFU-STB-CLI-ID          PIC 9(08) VALUE ZEROS.
           05 MFU-STB-CLI-NOME        PIC X(40) VALUE SPACES.
           05 MFU-STB-CLI-SCORE       PIC 9(03) VALUE ZEROS.
           05 MFU-STB-CLI-LIMITE      PIC 9(10)V99 VALUE ZEROS.
           05 MFU-STB-CLI-STATUS      PIC X(01) VALUE SPACES.

      *--- Sqlcode simulado para mocks de SQL ---
       01 MFU-STUB-SQLCODE            PIC S9(04) VALUE ZEROS.

      *--- Dados para mock de cursor (ate 5 registros) ---
       01 MFU-STUB-CURSOR.
           05 MFU-STB-CUR-QTD         PIC 9(02) VALUE ZEROS.
           05 MFU-STB-CUR-POS         PIC 9(02) VALUE ZEROS.
           05 MFU-STB-CUR-REG         OCCURS 5.
               10 MFU-STB-CUR-ID      PIC 9(08) VALUE ZEROS.
               10 MFU-STB-CUR-NOME    PIC X(40) VALUE SPACES.
               10 MFU-STB-CUR-SCORE   PIC 9(03) VALUE ZEROS.

      *--- Seam de taxa: valor forcado para teste ---
       01 MFU-SEAM-TAXA-FORCADA       PIC 9(03)V9999 VALUE ZEROS.
       01 MFU-SEAM-TAXA-USAR-FORCADA  PIC X(01)      VALUE 'N'.
           88 USAR-TAXA-FORCADA                      VALUE 'S'.
