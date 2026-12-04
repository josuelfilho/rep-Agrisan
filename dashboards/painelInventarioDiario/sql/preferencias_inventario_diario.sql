/* =====================================================================================
   AGRISAN - INVENTARIO DIARIO - PREFERENCIAS (TSIPAR, CODUSU = 0)
   Rodar uma vez em cada base (teste e producao). MERGE: nao duplica se rodar de novo e NAO sobrescreve
   valores ja configurados (so cria o que falta).
   TIPO: 'T' = texto, 'I' = inteiro.
   Se a base exigir outras colunas obrigatorias na TSIPAR (ex.: MODULO, CLASSE), criar as preferencias pela tela
   Preferencias com as mesmas chaves, descricoes e tipos abaixo.
   AD_HBTRMOVSINV (logico, ja existente) continua ligando/desligando a trava de movimentacao (iteEPJ).
   ===================================================================================== */
MERGE INTO TSIPAR P
USING (
          SELECT 'AD_INVDIAEMP'      AS CHAVE, '[AGRISAN] Lista de Empresas Inventário Diário'            AS DESCRICAO, 'T' AS TIPO, '1,10,15'  AS TEXTO, NULL AS INTEIRO FROM DUAL
UNION ALL SELECT 'AD_INVDIAEMAIL',            '[AGRISAN] E-mails que recebem as cópias do Inventário Diário', 'T',         NULL,                NULL FROM DUAL
UNION ALL SELECT 'AD_INVDIAUSU',              '[AGRISAN] Usuários que recebem o alerta do Inventário Diário', 'T',         '184',               NULL FROM DUAL
UNION ALL SELECT 'AD_INVDIAMODEM',            '[AGRISAN] Modelo de e-mail do Inventário Diário',              'I',         NULL,                NULL FROM DUAL
UNION ALL SELECT 'AD_INVDIAREGIME',           '[AGRISAN] Dias de trabalho do Inventário Diário (SEG-SEX/SEG-SAB)', 'T',    'SEG-SEX',           NULL FROM DUAL
UNION ALL SELECT 'AD_INVDIAFERIAD',         '[AGRISAN] Feriados do Inventário Diário (dd/mm/aaaa)',        'T',         NULL,                NULL FROM DUAL
) N
ON (P.CHAVE = N.CHAVE AND P.CODUSU = 0)
WHEN NOT MATCHED THEN
  INSERT (CHAVE, CODUSU, DESCRICAO, TIPO, TEXTO, INTEIRO)
  VALUES (N.CHAVE, 0, N.DESCRICAO, N.TIPO, N.TEXTO, N.INTEIRO);

COMMIT;

/* CONFERENCIA */
SELECT CHAVE, CODUSU, DESCRICAO, TIPO, TO_CHAR(SUBSTR(TEXTO, 1, 200)) AS TEXTO, INTEIRO
  FROM TSIPAR WHERE CHAVE LIKE 'AD_INVDIA%' OR CHAVE = 'AD_HBTRMOVSINV' ORDER BY CHAVE;
