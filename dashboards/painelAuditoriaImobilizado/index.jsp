<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isELIgnored="false" %>
<%--
  DASHBOARD HTML5 - AUDITORIA IMOBILIZADO PAINEL (AGRISAN)
  - POSICAO DO ATIVO IMOBILIZADO NA DATA DE REFERENCIA (:DTREFERENCIA - PARAMETRO DO DASHBOARD, TIPO DATA)
    COM AUDITORIA FOTOGRAFICA DOS BENS (FOTO GRAVADA NO CADASTRO DO BEM)
  - TABELAS: TCIBEM, TGFPRO, TCBPLA, TSIEMP, TSICID, TCILOC/TFPDEP, TCIMOV, TCISAL, TCITAX (BANCO ORACLE)
  - CAMPOS ADICIONAIS EXIGIDOS EM TCIBEM (CRIAR NO DICIONARIO DA AGRISAN SE AINDA NAO EXISTIREM):
      AD_IMAGEMBEM     (IMAGEM/BLOB)  - FOTO DO BEM
      AD_NROPATRIMONIO (TEXTO)        - NUMERO DE PATRIMONIO (PLAQUETA)
      AD_CODCID        (INTEIRO)      - CIDADE ONDE O BEM ESTA (TSICID)
  - FOTOS: O BLOB E CONVERTIDO EM BASE64 NO SERVIDOR E EMITIDO UMA UNICA VEZ NO ARRAY JS FOTOS[]
  - CARTOES KPI, FILTROS (BUSCA, FOTO, EMPRESA, CATEGORIA, SITUACAO), VISAO EM GRADE/LISTA, DETALHE DO BEM E EXPORTACAO CSV
  - NAO ESCONDE A MOLDURA NATIVA DO GADGET: A BARRA LATERAL DE FILTROS E NECESSARIA PARA INFORMAR A DATA DE REFERENCIA
  OBS: NAO USAR TEMPLATE LITERALS COM CIFRAO+CHAVE NO JS (O JSP INTERPRETA COMO EL).
  OBS: O SANKHYA ENTREGA A PAGINA EM LATIN-1: SIMBOLOS FORA DELE (TRACO LONGO, SETAS...) VIRAM "?". USAR ENTIDADES HTML.
--%>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%@ page import="java.util.Base64" %>
<%@ page import="java.util.Map" %>
<%@ page import="br.com.sankhya.modelcore.auth.AuthenticationInfo" %>


<snk:query var="dadosBens">
SELECT  T.STATUS,
        T.AD_IMAGEMBEM,
        CASE WHEN NVL(DBMS_LOB.GETLENGTH(T.AD_IMAGEMBEM), 0) > 0 THEN 'S' ELSE 'N' END AS TEM_FOTO,
        :DTREFERENCIA AS DTREF,
        T.CODEMP,
        T.NOMEFANTASIA,
        T.CONTA,
        T.DESCRCTA,
        NVL(T.DESCRCTA, '(Sem conta contabil)') AS CATEGORIA,
        T.CODPROD,
        T.DESCRPROD,
        T.MARCA,
        T.AD_NROPATRIMONIO,
        T.CODBEM,
        T.NOMECID,
        T.DESCRABREV,
        T.DEPARTAMENTO,
        T.DTCOMPRA,
        T.DTINICIODEP,
        T.DTFIMDEP,
        T.VLRAQUISICAO,
        T.VLRDEP,
        T.DEPMES,
        T.TOTALDEP,
        T.SALDO,
        T.TAXA,
        T.NUMNOTA,
        T.DTBAIXA,
        T.NUMNOTABAIXA
FROM
(SELECT	'N' AS STATUS,
		BEM.AD_IMAGEMBEM,
		BEM.CODEMP,
		(SELECT NOMEFANTASIA FROM TSIEMP WHERE CODEMP = BEM.CODEMP) AS NOMEFANTASIA,
		(SELECT CTACTB FROM TCBPLA WHERE CODCTACTB = PRO.CODCTACTB) AS CONTA,
		(SELECT DESCRCTA FROM TCBPLA WHERE CODCTACTB = PRO.CODCTACTB) AS DESCRCTA,
		PRO.CODPROD,
		PRO.DESCRPROD,
		PRO.MARCA,
		BEM.AD_NROPATRIMONIO,
		BEM.CODBEM,
		CID.NOMECID,
		BEM.DESCRABREV,
		(SELECT	TO_CHAR(LOC.CODDEPTO) || ' - ' || DEP.DESCRDEP
		 FROM	TCILOC LOC, TFPDEP DEP
		 WHERE	LOC.CODDEPTO = DEP.CODDEP
		 AND	LOC.CODPROD = BEM.CODPROD
		 AND	LOC.CODBEM = BEM.CODBEM
		 AND	LOC.DTENTRADA = (SELECT MAX(LOC1.DTENTRADA)
								 FROM	TCILOC LOC1
								 WHERE	LOC1.CODPROD = LOC.CODPROD
								 AND	LOC1.CODBEM = LOC.CODBEM
								 AND	LOC1.DTENTRADA <= :DTREFERENCIA)) AS DEPARTAMENTO,
		BEM.DTCOMPRA,
		BEM.DTINICIODEP,
		BEM.DTFIMDEP,
		BEM.VLRAQUISICAO,
		BEM.VLRDEP,
		NVL((SELECT	MOV.VLRDEP
		 FROM	TCIMOV MOV
		 WHERE	MOV.CODPROD = BEM.CODPROD
		 AND	MOV.CODBEM = BEM.CODBEM
		 AND	MOV.REFERENCIA = (SELECT 	MAX(MOV1.REFERENCIA)
								   FROM		TCIMOV MOV1
								   WHERE	MOV1.CODPROD = MOV.CODPROD
								   AND		MOV1.CODBEM = MOV.CODBEM
								   AND		TO_CHAR(MOV1.REFERENCIA, 'YYYYMM') = TO_CHAR(:DTREFERENCIA, 'YYYYMM'))), 0) AS DEPMES,
		NVL((SELECT	SAL.TOTALDEP
		 FROM	TCISAL SAL
		 WHERE	SAL.CODPROD = BEM.CODPROD
		 AND	SAL.CODBEM = BEM.CODBEM
		 AND	SAL.REFERENCIA = (SELECT 	MAX(SAL1.REFERENCIA)
								   FROM		TCISAL SAL1
								   WHERE	SAL1.CODPROD = SAL.CODPROD
								   AND		SAL1.CODBEM = SAL.CODBEM
								   AND		SAL1.REFERENCIA <= :DTREFERENCIA)), 0) AS TOTALDEP,
		NVL((SELECT	SAL.SALDO - SAL.TOTALDEP
		 FROM	TCISAL SAL
		 WHERE	SAL.CODPROD = BEM.CODPROD
		 AND	SAL.CODBEM = BEM.CODBEM
		 AND	SAL.REFERENCIA = (SELECT 	MAX(SAL1.REFERENCIA)
								   FROM		TCISAL SAL1
								   WHERE	SAL1.CODPROD = SAL.CODPROD
								   AND		SAL1.CODBEM = SAL.CODBEM
								   AND		SAL1.REFERENCIA <= :DTREFERENCIA)), BEM.VLRDEP - BEM.VLRSALDO) AS SALDO,
		CASE WHEN EXISTS (SELECT 1 FROM TCITAX WHERE CODPROD = BEM.CODPROD AND CODBEM = BEM.CODBEM)
		THEN NVL((SELECT	TAX.TAXA
			  FROM 		TCITAX TAX
			  WHERE 	TAX.CODPROD = BEM.CODPROD
			  AND 		TAX.CODBEM = BEM.CODBEM
			  AND		TAX.DTINICIO = (SELECT MAX(T.DTINICIO) FROM TCITAX T WHERE T.CODPROD = TAX.CODPROD AND T.CODBEM = TAX.CODBEM AND T.DTINICIO <= :DTREFERENCIA)), 0)
		ELSE NVL((SELECT	TAX.TAXA
			  FROM 		TCITAX TAX
			  WHERE 	TAX.CODPROD = BEM.CODPROD
			  AND 		TAX.CODBEM = '<TODOS>'
			  AND		TAX.DTINICIO = (SELECT MAX(T.DTINICIO) FROM TCITAX T WHERE T.CODPROD = TAX.CODPROD AND T.CODBEM = TAX.CODBEM AND T.DTINICIO <= :DTREFERENCIA)), 0)
		END AS TAXA,
		BEM.NUMNOTA,
		BEM.DTBAIXA,
		BEM.NUMNOTABAIXA
FROM		TGFPRO PRO
INNER JOIN 	TCIBEM BEM ON BEM.CODPROD = PRO.CODPROD
LEFT JOIN 	TSICID CID ON CID.CODCID = BEM.AD_CODCID
WHERE	BEM.CODBEM <> '<TODOS>'
AND		(BEM.DTBAIXA IS NULL OR BEM.DTBAIXA > :DTREFERENCIA)
AND		BEM.DTCOMPRA <= :DTREFERENCIA

UNION ALL

SELECT	'S' AS STATUS,
		BEM.AD_IMAGEMBEM,
		BEM.CODEMP,
		(SELECT NOMEFANTASIA FROM TSIEMP WHERE CODEMP = BEM.CODEMP) AS NOMEFANTASIA,
		(SELECT CTACTB FROM TCBPLA WHERE CODCTACTB = PRO.CODCTACTB) AS CONTA,
		(SELECT DESCRCTA FROM TCBPLA WHERE CODCTACTB = PRO.CODCTACTB) AS DESCRCTA,
		PRO.CODPROD,
		PRO.DESCRPROD,
		PRO.MARCA,
		BEM.AD_NROPATRIMONIO,
		BEM.CODBEM,
		CID.NOMECID,
		BEM.DESCRABREV,
		(SELECT	TO_CHAR(LOC.CODDEPTO) || ' - ' || DEP.DESCRDEP
		 FROM	TCILOC LOC, TFPDEP DEP
		 WHERE	LOC.CODDEPTO = DEP.CODDEP
		 AND	LOC.CODPROD = BEM.CODPROD
		 AND	LOC.CODBEM = BEM.CODBEM
		 AND	LOC.DTENTRADA = (SELECT MAX(LOC1.DTENTRADA)
								 FROM	TCILOC LOC1
								 WHERE	LOC1.CODPROD = LOC.CODPROD
								 AND	LOC1.CODBEM = LOC.CODBEM
								 AND	LOC1.DTENTRADA <= :DTREFERENCIA)) AS DEPARTAMENTO,
		BEM.DTCOMPRA,
		BEM.DTINICIODEP,
		BEM.DTFIMDEP,
		BEM.VLRAQUISICAO,
		BEM.VLRDEP,
		NVL((SELECT	MOV.VLRDEP
		 FROM	TCIMOV MOV
		 WHERE	MOV.CODPROD = BEM.CODPROD
		 AND	MOV.CODBEM = BEM.CODBEM
		 AND	MOV.REFERENCIA = (SELECT 	MAX(MOV1.REFERENCIA)
								   FROM		TCIMOV MOV1
								   WHERE	MOV1.CODPROD = MOV.CODPROD
								   AND		MOV1.CODBEM = MOV.CODBEM
								   AND		TO_CHAR(MOV1.REFERENCIA, 'YYYYMM') = TO_CHAR(:DTREFERENCIA, 'YYYYMM'))), 0) AS DEPMES,
		NVL((SELECT	SAL.TOTALDEP
		 FROM	TCISAL SAL
		 WHERE	SAL.CODPROD = BEM.CODPROD
		 AND	SAL.CODBEM = BEM.CODBEM
		 AND	SAL.REFERENCIA = (SELECT 	MAX(SAL1.REFERENCIA)
								   FROM		TCISAL SAL1
								   WHERE	SAL1.CODPROD = SAL.CODPROD
								   AND		SAL1.CODBEM = SAL.CODBEM
								   AND		SAL1.REFERENCIA <= :DTREFERENCIA)), 0) AS TOTALDEP,
		NVL((SELECT	SAL.SALDO - SAL.TOTALDEP
		 FROM	TCISAL SAL
		 WHERE	SAL.CODPROD = BEM.CODPROD
		 AND	SAL.CODBEM = BEM.CODBEM
		 AND	SAL.REFERENCIA = (SELECT 	MAX(SAL1.REFERENCIA)
								   FROM		TCISAL SAL1
								   WHERE	SAL1.CODPROD = SAL.CODPROD
								   AND		SAL1.CODBEM = SAL.CODBEM
								   AND		SAL1.REFERENCIA <= :DTREFERENCIA)), BEM.VLRDEP - BEM.VLRSALDO) AS SALDO,
		CASE WHEN EXISTS (SELECT 1 FROM TCITAX WHERE CODPROD = BEM.CODPROD AND CODBEM = BEM.CODBEM)
		THEN NVL((SELECT	TAX.TAXA
			  FROM 		TCITAX TAX
			  WHERE 	TAX.CODPROD = BEM.CODPROD
			  AND 		TAX.CODBEM = BEM.CODBEM
			  AND		TAX.DTINICIO = (SELECT MAX(T.DTINICIO) FROM TCITAX T WHERE T.CODPROD = TAX.CODPROD AND T.CODBEM = TAX.CODBEM AND T.DTINICIO <= :DTREFERENCIA)), 0)
		ELSE NVL((SELECT	TAX.TAXA
			  FROM 		TCITAX TAX
			  WHERE 	TAX.CODPROD = BEM.CODPROD
			  AND 		TAX.CODBEM = '<TODOS>'
			  AND		TAX.DTINICIO = (SELECT MAX(T.DTINICIO) FROM TCITAX T WHERE T.CODPROD = TAX.CODPROD AND T.CODBEM = TAX.CODBEM AND T.DTINICIO <= :DTREFERENCIA)), 0)
		END AS TAXA,
		BEM.NUMNOTA,
		BEM.DTBAIXA,
		BEM.NUMNOTABAIXA
FROM		TGFPRO PRO
INNER JOIN 	TCIBEM BEM ON BEM.CODPROD = PRO.CODPROD
LEFT JOIN 	TSICID CID ON CID.CODCID = BEM.AD_CODCID
WHERE	BEM.CODBEM <> '<TODOS>'
AND		BEM.DTBAIXA IS NOT NULL
AND		BEM.DTBAIXA <= :DTREFERENCIA
AND		BEM.DTCOMPRA <= :DTREFERENCIA) T
ORDER BY	T.NOMEFANTASIA, T.DESCRCTA, T.DESCRPROD, T.CODBEM


</snk:query>

<!DOCTYPE html>
<html lang="pt-br">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Auditoria Imobilizado</title>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.4.0/css/all.min.css">
    <!-- FONTE INTER (GOOGLE FONTS). SEM INTERNET/BLOQUEADA, CAI PARA SEGOE UI -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <style>
        /* --- VARIÁVEIS (IDENTIDADE VISUAL AGRISAN) --------------- */
        :root {
            --primary:    #0f7b6c;
            --primary-600:#0b6457;
            --primary-50: #e7f4f1;
            --agr-dark:   #014530;
            --agr-mid:    #03583c;
            --agr-orange: #f26b0f;
            --blue:   #2563eb;
            --indigo: #0f7b6c;   /* destaque principal = verde Agrisan */
            --green:  #0f7b6c;
            --red:    #c0262d;
            --yellow: #b45309;
            --orange: #f26b0f;
            --purple: #7c3aed;
            --dark:   #014530;
            --slate:  #1d2633;
            --muted:  #6b7686;
            --border: #e4e8ee;
            --light:  #f6f9fb;
            --white:  #ffffff;
            --radius: 12px;
            --shadow: 0 1px 2px rgba(16,24,40,.05), 0 1px 3px rgba(16,24,40,.07);
            --shadow-md: 0 1px 2px rgba(16,24,40,.05), 0 1px 3px rgba(16,24,40,.07);
        }

        * { box-sizing: border-box; }

        body {
            background: #f3f5f8;
            font-family: 'Inter', 'Segoe UI Variable', 'Segoe UI', Roboto, Arial, sans-serif;
            font-size: 12px;
            color: var(--slate);
            padding: 8px 10px 10px;
            -webkit-font-smoothing: antialiased;
        }

        /* --- CABEÇALHO (PADRÃO AGRISAN) -------------------------- */
        .hero {
            position: relative; overflow: hidden;
            border-radius: 12px; padding: 8px 12px; color: #fff;
            background: linear-gradient(120deg, #014530 0%, #03583c 50%, #0b7a4f 100%);
            box-shadow: var(--shadow); border-bottom: 3px solid var(--agr-orange);
            display: flex; flex-wrap: wrap; align-items: center; gap: 8px 14px;
            margin-bottom: 10px;
        }
        .hero:before {
            content: ""; position: absolute; border-radius: 50%; background: rgba(255,255,255,.06);
            pointer-events: none; width: 200px; height: 200px; right: -50px; top: -120px;
        }
        .hero .logo {
            width: 40px; height: 40px; border-radius: 10px; flex: none; display: block; position: relative;
            box-shadow: 0 0 0 2px rgba(255,255,255,.18), 0 2px 6px rgba(0,0,0,.25);
        }
        .hero .ttl { flex: 1; min-width: 160px; position: relative; }
        .hero h1 { margin: 0; font-size: 17px; font-weight: 700; letter-spacing: -.01em; line-height: 1.2; color: #fff; }
        .hero p  { margin: 1px 0 0; opacity: .8; font-size: 12px; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .hero .btn-refresh { position: relative; background: rgba(255,255,255,.14); border: 1px solid rgba(255,255,255,.25); }
        .hero .btn-refresh:hover { background: rgba(255,255,255,.24); }
        .btn-refresh {
            display: inline-flex; align-items: center; gap: 6px;
            background: var(--primary); color: #fff; border: none;
            padding: 7px 14px; border-radius: 8px;
            font-size: 11.5px; font-weight: 700; cursor: pointer;
            transition: background .15s;
        }
        .btn-refresh:hover { background: var(--primary-600); }

        /* --- AVISO ----------------------------------------------- */
        .warn-bar {
            background: #fef9c3; border: 1px solid #fde68a; color: #854d0e;
            border-radius: 10px; padding: 8px 14px; font-size: 11px;
            font-weight: 600; margin-bottom: 12px;
            display: flex; align-items: center; gap: 7px;
        }

        /* --- KPI GRID -------------------------------------------- */
        .kpi-grid {
            display: grid;
            grid-template-columns: repeat(6, 1fr);
            gap: 12px;
            margin-bottom: 16px;
        }

        .kpi-card {
            background: var(--white);
            border-radius: var(--radius);
            box-shadow: var(--shadow-md);
            overflow: hidden;
            display: flex;
            flex-direction: column;
            transition: transform .15s, box-shadow .15s;
        }
        .kpi-card:hover {
            transform: translateY(-2px);
            box-shadow: 0 8px 24px rgba(0,0,0,.10);
        }

        .kpi-accent { height: 4px; }

        .kpi-body {
            padding: 14px 16px 12px;
            flex: 1;
            display: flex;
            flex-direction: column;
        }

        .kpi-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            margin-bottom: 10px;
        }

        .kpi-label {
            font-size: 10px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: .6px;
            color: var(--muted);
        }

        .kpi-icon {
            width: 30px; height: 30px;
            border-radius: 8px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 12px;
            color: #fff;
            flex-shrink: 0;
        }

        .kpi-value {
            font-size: 20px;
            font-weight: 900;
            letter-spacing: -.5px;
            line-height: 1;
            margin-bottom: 5px;
        }
        .kpi-value small { font-size: 12px; font-weight: 700; color: var(--muted); }

        .kpi-sub {
            font-size: 10.5px;
            color: var(--muted);
            display: flex;
            align-items: center;
            gap: 5px;
            flex-wrap: wrap;
        }

        .kpi-pill {
            display: inline-flex;
            align-items: center;
            gap: 3px;
            padding: 2px 7px;
            border-radius: 20px;
            font-size: 10px;
            font-weight: 700;
        }
        .pill-green  { background: #dcfce7; color: #166534; }
        .pill-red    { background: #fee2e2; color: #991b1b; }
        .pill-yellow { background: #fef9c3; color: #854d0e; }
        .pill-blue   { background: #dbeafe; color: #1d4ed8; }
        .pill-purple { background: #f3e8ff; color: #6b21a8; }
        .pill-gray   { background: #f1f5f9; color: #475569; }

        .tag-novo {
            background: var(--agr-orange); color: #fff; font-size: 8px; font-weight: 800;
            padding: 1px 5px; border-radius: 4px; letter-spacing: .5px;
            text-transform: uppercase; margin-left: 5px; vertical-align: middle;
        }

        /* --- BARRA DE PROGRESSO KPI ------------------------------ */
        .kpi-bar {
            height: 4px;
            background: #e2e8f0;
            border-radius: 2px;
            margin-top: 8px;
            overflow: hidden;
        }
        .kpi-bar-fill {
            height: 100%;
            border-radius: 2px;
            transition: width .6s ease;
        }

        /* --- SEÇÃO ----------------------------------------------- */
        .section-card {
            background: var(--white);
            border-radius: var(--radius);
            box-shadow: var(--shadow-md);
            overflow: hidden;
        }

        .section-head {
            display: flex;
            align-items: center;
            justify-content: space-between;
            padding: 14px 20px;
            border-bottom: 1px solid var(--border);
            background: var(--white);
            gap: 10px;
            flex-wrap: wrap;
        }
        .section-head-left {
            display: flex;
            align-items: center;
            gap: 10px;
        }
        .section-head-icon {
            width: 32px; height: 32px;
            border-radius: 8px;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 13px;
            color: #fff;
        }
        .section-head-title {
            font-size: 14px;
            font-weight: 800;
            color: var(--dark);
        }
        .section-head-count {
            font-size: 11px;
            color: var(--muted);
            font-weight: 500;
        }

        /* --- BARRA DE FILTROS ------------------------------------ */
        .toolbar {
            display: flex;
            align-items: center;
            gap: 10px;
            padding: 12px 16px;
            border-bottom: 1px solid var(--border);
            background: var(--light);
            flex-wrap: wrap;
        }
        .tbl-filter {
            flex: 1 1 260px;
            min-width: 220px;
            padding: 7px 12px 7px 34px; border: 1px solid var(--border);
            border-radius: 8px; font-size: 12px; outline: none; color: var(--slate);
            background: var(--white) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%2364748b' stroke-width='2'%3E%3Ccircle cx='11' cy='11' r='8'/%3E%3Cline x1='21' y1='21' x2='16.65' y2='16.65'/%3E%3C/svg%3E") no-repeat 10px center;
            transition: border-color .15s;
        }
        .tbl-filter:focus { border-color: var(--primary); box-shadow: 0 0 0 3px var(--primary-50); }

        .fsel {
            border: 1px solid var(--border); border-radius: 8px;
            padding: 7px 10px; font-size: 11.5px; background: var(--white);
            color: var(--slate); outline: none; max-width: 220px;
        }
        .fsel:focus { border-color: var(--primary); }

        /* --- MULTI-SELECAO (EMPRESA) ----------------------------- */
        .msel { position: relative; display: inline-block; }
        .msel-btn {
            display: inline-flex; align-items: center; gap: 8px;
            border: 1px solid var(--border); border-radius: 8px;
            padding: 7px 10px; font-size: 11.5px; background: var(--white);
            color: var(--slate); outline: none; cursor: pointer;
            max-width: 260px; min-width: 170px; text-align: left;
        }
        .msel-btn:hover  { border-color: #cbd5e1; }
        .msel.open .msel-btn { border-color: var(--primary); }
        .msel-btn .msel-txt {
            flex: 1 1 auto; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;
        }
        .msel-btn .msel-badge {
            background: var(--primary); color: #fff; border-radius: 999px;
            font-size: 9.5px; font-weight: 700; padding: 1px 6px;
        }
        .msel-pop {
            display: none; position: absolute; z-index: 1050; top: calc(100% + 4px); left: 0;
            width: 290px; background: var(--white);
            border: 1px solid var(--border); border-radius: 10px;
            box-shadow: 0 8px 24px rgba(0,0,0,.12);
            padding: 8px;
        }
        .msel.open .msel-pop { display: block; }
        .msel-busca {
            width: 100%; box-sizing: border-box; margin-bottom: 6px;
            border: 1px solid var(--border); border-radius: 7px;
            padding: 6px 9px; font-size: 11.5px; color: var(--slate); outline: none;
        }
        .msel-busca:focus { border-color: var(--primary); }
        .msel-acts {
            display: flex; gap: 6px; padding-bottom: 6px; margin-bottom: 4px;
            border-bottom: 1px solid var(--border);
        }
        .msel-acts button {
            flex: 1; border: 1px solid var(--border); background: var(--light);
            border-radius: 6px; padding: 4px 6px; cursor: pointer;
            font-size: 10px; font-weight: 700; color: var(--muted);
        }
        .msel-acts button:hover { background: #e2e8f0; color: var(--slate); }
        .msel-list { max-height: 240px; overflow-y: auto; }
        .msel-item {
            display: flex; align-items: center; gap: 8px;
            padding: 5px 6px; border-radius: 6px; cursor: pointer;
            font-size: 11.5px; color: var(--slate);
        }
        .msel-item:hover { background: var(--light); }
        .msel-item input { cursor: pointer; margin: 0; }
        .msel-item span { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .msel-vazio { padding: 8px 6px; font-size: 11px; color: var(--muted); }

        .btn-export {
            display: inline-flex; align-items: center; gap: 6px;
            background: #dcfce7; color: #166534; border: 1px solid #bbf7d0;
            padding: 7px 13px; border-radius: 8px;
            font-size: 11.5px; font-weight: 700; cursor: pointer;
            transition: background .15s;
        }
        .btn-export:hover { background: #bbf7d0; }

        .flabel {
            font-size: 9.5px; font-weight: 700; text-transform: uppercase;
            letter-spacing: .6px; color: var(--muted); margin-right: -4px;
        }

        /* --- SEGMENTED ------------------------------------------- */
        .seg {
            display: inline-flex;
            background: #e2e8f0;
            border-radius: 8px;
            padding: 3px;
            gap: 2px;
        }
        .seg button {
            border: none; background: transparent; cursor: pointer;
            padding: 5px 11px; border-radius: 6px;
            font-size: 11px; font-weight: 700; color: var(--muted);
            display: inline-flex; align-items: center; gap: 5px;
            transition: background .15s, color .15s;
        }
        .seg button:hover { color: var(--slate); }
        .seg button.active { background: var(--white); color: var(--dark); box-shadow: var(--shadow); }
        .seg button.active.on-green { color: #166534; }
        .seg button.active.on-gray  { color: #475569; }

        /* --- GRADE DE CARTÕES ------------------------------------ */
        .grid-wrap { padding: 16px; }
        .bem-grid {
            display: grid;
            grid-template-columns: repeat(auto-fill, minmax(190px, 1fr));
            gap: 14px;
        }
        .bem-card {
            border: 1px solid var(--border);
            border-radius: 12px;
            background: var(--white);
            overflow: hidden;
            cursor: pointer;
            display: flex;
            flex-direction: column;
            transition: transform .15s, box-shadow .15s, border-color .15s;
        }
        .bem-card:hover {
            transform: translateY(-3px);
            box-shadow: 0 10px 24px rgba(0,0,0,.12);
            border-color: #cbd5e1;
        }
        .bem-thumb {
            position: relative;
            height: 150px;
            background: #f1f5f9;
            display: flex;
            align-items: center;
            justify-content: center;
            overflow: hidden;
            border-bottom: 3px solid var(--green);
        }
        .bem-card.sem-foto .bem-thumb {
            border-bottom: 3px dashed #cbd5e1;
            background: repeating-linear-gradient(45deg, #f8fafc, #f8fafc 8px, #f1f5f9 8px, #f1f5f9 16px);
        }
        .bem-card.baixado .bem-thumb { border-bottom-color: var(--orange); }
        .bem-thumb img { width: 100%; height: 100%; object-fit: cover; display: block; }
        .bem-noimg {
            display: flex; flex-direction: column; align-items: center; gap: 6px;
            color: #cbd5e1; font-size: 10px; font-weight: 700;
            text-transform: uppercase; letter-spacing: .5px;
        }
        .bem-noimg i { font-size: 26px; }

        .bem-selo {
            position: absolute; top: 8px; left: 8px;
            font-size: 9px; font-weight: 800; letter-spacing: .5px;
            padding: 3px 8px; border-radius: 20px; text-transform: uppercase;
            box-shadow: 0 2px 6px rgba(0,0,0,.15);
        }
        .selo-com  { background: var(--green);  color: #fff; }
        .selo-sem  { background: #94a3b8;       color: #fff; }
        .selo-baix { background: var(--orange); color: #fff; }

        .bem-info { padding: 9px 11px 11px; display: flex; flex-direction: column; flex: 1; }
        .bem-cod  { font-size: 9.5px; color: var(--muted); font-weight: 700; letter-spacing: .3px; }
        .bem-desc {
            font-size: 11.5px; font-weight: 700; color: var(--slate);
            line-height: 1.3; margin: 3px 0 5px;
            display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical;
            overflow: hidden; min-height: 30px;
        }
        .bem-marca { font-size: 9.5px; color: var(--muted); text-transform: uppercase; letter-spacing: .4px; }
        .bem-vlr   { font-size: 11.5px; font-weight: 800; color: var(--slate); margin-top: auto; padding-top: 6px; }

        /* --- TABELA ---------------------------------------------- */
        .table-wrap { overflow-x: auto; }

        table.ktable {
            width: 100%;
            border-collapse: collapse;
            font-size: 11.5px;
        }
        table.ktable thead tr { background: var(--agr-mid); }
        table.ktable thead th {
            padding: 10px 12px;
            font-size: 9.5px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: .6px;
            color: rgba(255,255,255,.7);
            white-space: nowrap;
            border: none;
        }
        table.ktable tbody td {
            padding: 8px 12px;
            border-bottom: 1px solid #f1f5f9;
            vertical-align: middle;
        }
        table.ktable tbody tr { cursor: pointer; }
        table.ktable tbody tr:last-child td { border-bottom: none; }
        table.ktable tbody tr:hover { background: #f8fafc; }
        table.ktable tbody tr.row-sem  { background: #fcfcfd; }
        table.ktable tbody tr.row-baix { background: #fff7ed; }
        table.ktable tfoot td {
            padding: 10px 12px;
            background: var(--agr-mid);
            color: rgba(255,255,255,.9);
            font-weight: 700;
            font-size: 11.5px;
            border: none;
        }

        .mini-thumb {
            width: 46px; height: 34px; border-radius: 6px; object-fit: cover;
            border: 2px solid var(--green); display: block; background: #f1f5f9;
        }
        .mini-none {
            width: 46px; height: 34px; border-radius: 6px;
            border: 2px dashed #cbd5e1; display: flex; align-items: center;
            justify-content: center; color: #cbd5e1; font-size: 12px; background: #f8fafc;
        }

        .td-right   { text-align: right; white-space: nowrap; }
        .td-center  { text-align: center; }
        .text-pos   { color: #059669; font-weight: 700; }
        .text-neg   { color: #dc2626; font-weight: 700; }
        .text-muted2{ color: var(--muted); }

        .bem-name   { font-weight: 700; color: var(--slate); font-size: 11.5px; }
        .bem-sub    { font-size: 10px; color: var(--muted); margin-top: 1px; }
        .code-chip {
            font-family: 'Courier New', monospace;
            font-size: 10px; background: #f1f5f9; color: var(--slate);
            padding: 1px 5px; border-radius: 4px;
        }

        .badge-st {
            display: inline-block; font-size: 9px; font-weight: 800;
            padding: 2px 8px; border-radius: 12px; letter-spacing: .3px;
        }
        .st-com  { background: #dcfce7; color: #166534; }
        .st-sem  { background: #f1f5f9; color: #475569; }
        .st-baix { background: #ffedd5; color: #9a3412; }

        /* --- SORT ------------------------------------------------ */
        th.sortable { cursor: pointer; user-select: none; white-space: nowrap; }
        th.sortable .sort-icon { margin-left: 4px; opacity: .35; font-size: 9px; }
        th.sort-asc .sort-icon, th.sort-desc .sort-icon { opacity: 1; color: #fdba74; }

        /* --- VAZIO ----------------------------------------------- */
        .empty-state {
            padding: 50px 20px; text-align: center; color: #94a3b8;
        }
        .empty-state i { font-size: 34px; margin-bottom: 10px; display: block; opacity: .5; }

        /* --- MODAL ----------------------------------------------- */
        .modal-content { border: none; border-radius: var(--radius); overflow: hidden; }
        .modal-header {
            background: linear-gradient(120deg, #014530 0%, #03583c 60%, #0b7a4f 100%); color: #fff; border: none;
            border-bottom: 3px solid var(--agr-orange);
            padding: 13px 18px; align-items: center;
        }
        .modal-header .modal-title { font-size: 13.5px; font-weight: 800; }
        .modal-header .btn-close { filter: invert(1) grayscale(1); opacity: .8; }
        .modal-body { padding: 0; }

        .mgrid {
            display: grid;
            grid-template-columns: 300px 1fr;
            gap: 0;
        }
        .mfoto {
            background: #0e2a20;
            display: flex; align-items: center; justify-content: center;
            min-height: 320px; padding: 10px;
        }
        .mfoto img { max-width: 100%; max-height: 380px; object-fit: contain; border-radius: 8px; }
        .mfoto .no-photo { color: #475569; text-align: center; font-size: 11px; font-weight: 700; }
        .mfoto .no-photo i { font-size: 40px; display: block; margin-bottom: 8px; }

        .mdados { padding: 16px 18px; }
        .mdados h6 {
            font-size: 9.5px; font-weight: 800; text-transform: uppercase;
            letter-spacing: .7px; color: var(--muted);
            border-bottom: 1px solid var(--border); padding-bottom: 6px;
            margin: 0 0 10px;
        }
        .mdados h6 + h6, .mgroup + .mgroup h6 { margin-top: 16px; }
        .mrow-grid {
            display: grid; grid-template-columns: repeat(3, 1fr); gap: 9px 16px;
        }
        .mfield .mlbl { font-size: 9.5px; color: var(--muted); font-weight: 700; text-transform: uppercase; letter-spacing: .4px; }
        .mfield .mval { font-size: 12px; font-weight: 700; color: var(--slate); word-break: break-word; }
        .mfield.wide { grid-column: span 3; }
        .mfield.half { grid-column: span 2; }

        .mfoot {
            border-top: 1px solid var(--border); background: var(--light);
            padding: 10px 18px; display: flex; justify-content: space-between;
            align-items: center; gap: 10px; flex-wrap: wrap;
        }
        .mfoot .hint { font-size: 10.5px; color: var(--muted); }

        @media (max-width: 1400px) { .kpi-grid { grid-template-columns: repeat(3, 1fr); } }
        @media (max-width: 900px)  { .kpi-grid { grid-template-columns: repeat(2, 1fr); } .mgrid { grid-template-columns: 1fr; } }
    </style>
</head>
<body>

<%--
  =================================================================================
  1) DECODIFICAÇÃO DAS FOTOS (BLOB -> base64) - padrão "Pilar 5 - Veiculo"
     As imagens são emitidas UMA única vez no array JS FOTOS[] e reaproveitadas
     pela grade, pela lista e pelo modal (evita duplicar o base64 na página).
     SEM LIMITE DE TAMANHO: todas as fotos do escopo são carregadas na página.
  =================================================================================
--%>
<%
    long totalBytesFotos = 0;   /* so para exibir o peso carregado no cabecalho */
    int  fotosComErro    = 0;   /* falha de leitura do BLOB (nao e limite)      */
%>

<script>
/* Fotos dos bens (base64) - geradas no servidor a partir de TCIBEM.AD_IMAGEMBEM */
var FOTOS = {};
<c:set var="ix" value="0"/>
<c:forEach items="${dadosBens.rows}" var="row">
<c:set var="ix" value="${ix + 1}"/>
<%
    pageContext.removeAttribute("fotoB64");
    Object rowObj = pageContext.findAttribute("row");
    if (rowObj instanceof Map) {
        Object img = ((Map) rowObj).get("AD_IMAGEMBEM");
        try {
            byte[] bytes = null;
            if (img instanceof java.sql.Blob) {
                java.sql.Blob blob = (java.sql.Blob) img;
                long len = blob.length();
                if (len > 0) {
                    bytes = blob.getBytes(1, (int) len);
                }
            } else if (img instanceof byte[]) {
                byte[] raw = (byte[]) img;
                if (raw.length > 0) {
                    bytes = raw;
                }
            }
            if (bytes != null) {
                totalBytesFotos += bytes.length;
                pageContext.setAttribute("fotoB64", Base64.getEncoder().encodeToString(bytes));
            }
        } catch (Exception e) {
            fotosComErro++;
        }
    }
%><c:if test="${not empty fotoB64}">FOTOS[${ix}]="${fotoB64}";
</c:if></c:forEach>
<%
    pageContext.setAttribute("fotosComErro", new Integer(fotosComErro));
    pageContext.setAttribute("fotosMB", new Long(totalBytesFotos / (1024 * 1024)));
%>
</script>

<%--
  =================================================================================
  2) ACUMULAÇÃO DE TOTAIS PARA OS INDICADORES (JSTL puro - sem .size())
  =================================================================================
--%>
<c:set var="qtdBens"     value="0"/>
<c:set var="qtdComFoto"  value="0"/>
<c:set var="qtdSemFoto"  value="0"/>
<c:set var="qtdBaixados" value="0"/>
<c:set var="sumAquis"    value="0"/>
<c:set var="sumDeprec"   value="0"/>
<c:set var="sumDepMes"   value="0"/>
<c:set var="sumSaldo"    value="0"/>
<c:set var="dtRef"       value=""/>

<c:forEach items="${dadosBens.rows}" var="row">
    <c:set var="qtdBens"   value="${qtdBens  + 1}"/>
    <c:set var="sumAquis"  value="${sumAquis  + row.VLRAQUISICAO}"/>
    <c:set var="sumDeprec" value="${sumDeprec + row.TOTALDEP}"/>
    <c:set var="sumDepMes" value="${sumDepMes + row.DEPMES}"/>
    <c:set var="sumSaldo"  value="${sumSaldo  + row.SALDO}"/>
    <c:set var="dtRef"     value="${row.DTREF}"/>
    <c:choose>
        <c:when test="${row.TEM_FOTO == 'S'}"><c:set var="qtdComFoto" value="${qtdComFoto + 1}"/></c:when>
        <c:otherwise><c:set var="qtdSemFoto" value="${qtdSemFoto + 1}"/></c:otherwise>
    </c:choose>
    <c:if test="${row.STATUS == 'S'}"><c:set var="qtdBaixados" value="${qtdBaixados + 1}"/></c:if>
</c:forEach>

<c:set var="percCobertura" value="${qtdBens > 0 ? (qtdComFoto * 100) / qtdBens : 0}"/>
<c:set var="percDeprec"    value="${sumAquis > 0 ? (sumDeprec * 100) / sumAquis : 0}"/>

<!-- ============================================================== -->
<!--  CABEÇALHO                                                     -->
<!-- ============================================================== -->
<header class="hero">
    <img class="logo" src="data:image/png;base64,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" alt="Agrisan" width="64" height="64">
    <div class="ttl">
        <h1>Auditoria Imobilizado</h1>
        <p>Posição do ativo imobilizado e auditoria fotográfica dos bens<span id="subDtRef"></span> - <span id="subEscopo">${qtdBens} bens no escopo</span></p>
    </div>
    <button type="button" class="btn-refresh" onclick="window.location.reload();">
        <i class="fa-solid fa-rotate fa-xs"></i> Atualizar
    </button>
</header>

<c:if test="${fotosComErro > 0}">
<div class="warn-bar">
    <i class="fa-solid fa-triangle-exclamation"></i>
    ${fotosComErro} foto(s) não puderam ser lidas do cadastro (falha na leitura do BLOB AD_IMAGEMBEM).
    Os demais bens não foram afetados.
</div>
</c:if>

<!-- ============================================================== -->
<!--  INDICADORES KPI                                               -->
<!-- ============================================================== -->
<div class="kpi-grid">

    <!-- 1. Total de bens -->
    <div class="kpi-card">
        <div class="kpi-accent" style="background: var(--indigo);"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label">Total de Bens</span>
                <div class="kpi-icon" style="background: var(--indigo);"><i class="fa-solid fa-boxes-stacked fa-xs"></i></div>
            </div>
            <div class="kpi-value" style="color: var(--indigo);" id="kpiTotal">${qtdBens}</div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill pill-gray"><i class="fa-solid fa-layer-group fa-xs"></i> <span id="kpiCategorias"></span> categorias contábeis</span>
            </div>
        </div>
    </div>

    <!-- 2. Cobertura fotográfica -->
    <div class="kpi-card" style="border: 2px solid var(--primary);">
        <div class="kpi-accent" style="background: var(--green); height: 5px;"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label" style="color: var(--dark); font-weight: 800;">Cobertura Fotográfica <span class="tag-novo">novo</span></span>
                <div class="kpi-icon" style="background: var(--green);"><i class="fa-solid fa-camera fa-xs"></i></div>
            </div>
            <div class="kpi-value" style="color: var(--green);">
                <span id="kpiComFoto">${qtdComFoto}</span> <small>/ <span id="kpiComFotoBase">${qtdBens}</span></small>
            </div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill ${percCobertura < 33 ? 'pill-red' : percCobertura < 66 ? 'pill-yellow' : 'pill-green'}" id="kpiCoberturaPill">
                    <fmt:formatNumber value="${percCobertura}" maxFractionDigits="1"/>% dos bens já fotografados
                </span>
            </div>
            <div class="kpi-bar">
                <div class="kpi-bar-fill" id="kpiCoberturaBar" style="width: ${percCobertura}%; background: var(--green);"></div>
            </div>
        </div>
    </div>

    <!-- 3. Pendentes de foto -->
    <div class="kpi-card">
        <div class="kpi-accent" style="background: var(--red);"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label">Pendentes de Foto <span class="tag-novo">novo</span></span>
                <div class="kpi-icon" style="background: var(--red);"><i class="fa-solid fa-camera-rotate fa-xs"></i></div>
            </div>
            <div class="kpi-value ${qtdSemFoto > 0 ? 'text-neg' : 'text-pos'}" id="kpiSemFoto">${qtdSemFoto}</div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill pill-red" style="cursor:pointer;" onclick="setFiltroFoto('sem');">
                    <i class="fa-solid fa-filter fa-xs"></i> Ver somente pendentes
                </span>
            </div>
        </div>
    </div>

    <!-- 4. Valor de aquisição -->
    <div class="kpi-card">
        <div class="kpi-accent" style="background: var(--blue);"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label">Valor de Aquisição</span>
                <div class="kpi-icon" style="background: var(--blue);"><i class="fa-solid fa-dollar-sign fa-xs"></i></div>
            </div>
            <div class="kpi-value" style="color: var(--blue); font-size: 15px;" id="kpiAquis">
                <fmt:formatNumber value="${sumAquis}" type="currency"/>
            </div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill pill-blue" id="kpiAquisMedio">
                    <fmt:formatNumber value="${sumAquis / (qtdBens > 0 ? qtdBens : 1)}" type="currency"/> / bem
                </span>
            </div>
        </div>
    </div>

    <!-- 5. Depreciação acumulada -->
    <div class="kpi-card">
        <div class="kpi-accent" style="background: var(--orange);"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label">Depreciação Acum.</span>
                <div class="kpi-icon" style="background: var(--orange);"><i class="fa-solid fa-arrow-trend-down fa-xs"></i></div>
            </div>
            <div class="kpi-value" style="color: var(--orange); font-size: 15px;" id="kpiDeprec">
                <fmt:formatNumber value="${sumDeprec}" type="currency"/>
            </div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill pill-yellow" id="kpiDeprecPerc">
                    <fmt:formatNumber value="${percDeprec}" maxFractionDigits="1"/>% do valor de aquisição
                </span>
            </div>
            <div class="kpi-bar">
                <div class="kpi-bar-fill" id="kpiDeprecBar" style="width: ${percDeprec > 100 ? 100 : percDeprec}%; background: var(--orange);"></div>
            </div>
        </div>
    </div>

    <!-- 6. Saldo contábil -->
    <div class="kpi-card">
        <div class="kpi-accent" style="background: var(--dark);"></div>
        <div class="kpi-body">
            <div class="kpi-header">
                <span class="kpi-label">Saldo Contábil</span>
                <div class="kpi-icon" style="background: var(--dark);"><i class="fa-solid fa-scale-balanced fa-xs"></i></div>
            </div>
            <div class="kpi-value" style="color: var(--dark); font-size: 15px;" id="kpiSaldo">
                <fmt:formatNumber value="${sumSaldo}" type="currency"/>
            </div>
            <div class="kpi-sub" style="margin-top:6px;">
                <span class="kpi-pill pill-gray"><i class="fa-solid fa-box-archive fa-xs"></i> <span id="kpiBaixados">${qtdBaixados}</span> baixados no escopo</span>
            </div>
        </div>
    </div>

</div>

<!-- ============================================================== -->
<!--  PAINEL PRINCIPAL                                              -->
<!-- ============================================================== -->
<div class="section-card">

    <div class="section-head">
        <div class="section-head-left">
            <div class="section-head-icon" style="background: var(--slate);"><i class="fa-solid fa-images fa-sm"></i></div>
            <div>
                <div class="section-head-title">Bens do Imobilizado</div>
                <div class="section-head-count"><span id="countVisivel">${qtdBens}</span> de ${qtdBens} bens exibidos</div>
            </div>
        </div>
        <div style="display:flex; gap:6px; align-items:center; flex-wrap:wrap;">
            <span class="kpi-pill pill-green"><i class="fa-solid fa-camera fa-xs"></i> <span id="chipCom">${qtdComFoto}</span> com foto</span>
            <span class="kpi-pill pill-gray"><i class="fa-solid fa-ban fa-xs"></i> <span id="chipSem">${qtdSemFoto}</span> sem foto</span>
        </div>
    </div>

    <!-- BARRA DE FILTROS -->
    <div class="toolbar">
        <input id="tblFilter" class="tbl-filter" type="text" placeholder="Buscar por código, patrimônio, descrição, marca, departamento..."/>

        <span class="flabel">Situação da foto</span>
        <div class="seg" id="segFoto">
            <button type="button" class="active" data-f="todos">Todos</button>
            <button type="button" class="on-green" data-f="com"><i class="fa-solid fa-camera fa-xs"></i> Com foto</button>
            <button type="button" class="on-gray"  data-f="sem"><i class="fa-solid fa-ban fa-xs"></i> Sem foto</button>
        </div>

        <span class="flabel">Empresa</span>
        <div class="msel" id="mselEmpresa">
            <button type="button" class="msel-btn" id="mselEmpresaBtn" title="Selecione uma ou mais empresas">
                <span class="msel-txt" id="mselEmpresaTxt">Todas as empresas</span>
                <span class="msel-badge" id="mselEmpresaBadge" style="display:none;">0</span>
                <i class="fa-solid fa-chevron-down fa-2xs" style="color:#94a3b8;"></i>
            </button>
            <div class="msel-pop" id="mselEmpresaPop">
                <input type="text" class="msel-busca" id="mselEmpresaBusca" placeholder="Buscar empresa..."/>
                <div class="msel-acts">
                    <button type="button" data-act="all">Marcar todas</button>
                    <button type="button" data-act="none">Limpar seleção</button>
                </div>
                <div class="msel-list" id="mselEmpresaList"></div>
            </div>
        </div>

        <span class="flabel">Categoria</span>
        <select id="selCategoria" class="fsel"><option value="">Todas as categorias</option></select>

        <span class="flabel">Situação dos bens</span>
        <select id="selStatus" class="fsel">
            <option value="N" selected="selected">Em atividade</option>
            <option value="S">Baixados</option>
            <option value="">Em atividade + baixados</option>
        </select>

        <div class="seg" id="segView" style="margin-left:auto;">
            <button type="button" class="active" data-v="grade"><i class="fa-solid fa-grip fa-xs"></i> Grade</button>
            <button type="button" data-v="lista"><i class="fa-solid fa-list fa-xs"></i> Lista</button>
        </div>

        <button type="button" class="btn-export" id="btnExport" title="Exporta os bens visiveis, na ordem atual da tela, em CSV para Excel">
            <i class="fa-solid fa-file-csv fa-xs"></i> Exportar lista
        </button>
    </div>

    <!-- --------------- VISÃO EM GRADE --------------- -->
    <div class="grid-wrap" id="viewGrade">
        <div class="bem-grid" id="bemGrid">
            <c:set var="ixg" value="0"/>
            <c:forEach items="${dadosBens.rows}" var="row">
                <c:set var="ixg" value="${ixg + 1}"/>
                <div class="bem-card ${row.TEM_FOTO == 'S' ? '' : 'sem-foto'} ${row.STATUS == 'S' ? 'baixado' : ''}"
                     id="card-${ixg}" data-idx="${ixg}" onclick="abrirDetalhe(${ixg});">
                    <div class="bem-thumb">
                        <c:choose>
                            <c:when test="${row.TEM_FOTO == 'S'}">
                                <img data-idx="${ixg}" class="jsfoto" alt="<c:out value='${row.DESCRPROD}'/>"/>
                                <span class="bem-selo ${row.STATUS == 'S' ? 'selo-baix' : 'selo-com'}">
                                    ${row.STATUS == 'S' ? 'Baixado' : 'Com foto'}
                                </span>
                            </c:when>
                            <c:otherwise>
                                <div class="bem-noimg"><i class="fa-solid fa-image"></i> Sem foto</div>
                                <span class="bem-selo ${row.STATUS == 'S' ? 'selo-baix' : 'selo-sem'}">
                                    ${row.STATUS == 'S' ? 'Baixado' : 'Pendente'}
                                </span>
                            </c:otherwise>
                        </c:choose>
                    </div>
                    <div class="bem-info">
                        <div class="bem-cod">
                            Cód. ${row.CODPROD} - Bem ${row.CODBEM}
                            <c:if test="${not empty row.AD_NROPATRIMONIO}"> - Pat. ${row.AD_NROPATRIMONIO}</c:if>
                        </div>
                        <div class="bem-desc" title="<c:out value='${row.DESCRPROD}'/>">${row.DESCRPROD}</div>
                        <div class="bem-marca">${empty row.MARCA ? '' : row.MARCA}</div>
                        <div class="bem-vlr"><fmt:formatNumber value="${row.VLRAQUISICAO}" type="currency"/></div>
                    </div>
                </div>
            </c:forEach>
        </div>
        <div class="empty-state" id="emptyGrade" style="display:none;">
            <i class="fa-solid fa-magnifying-glass"></i>
            Nenhum bem encontrado com os filtros aplicados.
        </div>
    </div>

    <!-- --------------- VISÃO EM LISTA --------------- -->
    <div id="viewLista" style="display:none;">
        <div class="table-wrap">
            <table class="ktable" id="mainTable">
                <thead>
                    <tr>
                        <th class="td-center">Foto</th>
                        <th class="sortable td-center" data-col="1">Situação <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable" data-col="2">Produto / Bem <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable" data-col="3">Conta Contábil <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable" data-col="4">Empresa <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable" data-col="5">Departamento <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-center" data-col="6">Nº Nota <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-center" data-col="7">Dt. Compra <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-center" data-col="8">Dt. Início Dep. <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-right"  data-col="9">Vlr. Aquisição <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-right"  data-col="10">Base Deprec. <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-right"  data-col="11">Deprec. Mês <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-right"  data-col="12">Deprec. Acum. <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-right"  data-col="13">Saldo <i class="sort-icon fa-solid fa-sort"></i></th>
                        <th class="sortable td-center" data-col="14">Taxa <i class="sort-icon fa-solid fa-sort"></i></th>
                    </tr>
                </thead>
                <tbody>
                    <c:set var="ixl" value="0"/>
                    <c:forEach items="${dadosBens.rows}" var="row">
                    <c:set var="ixl" value="${ixl + 1}"/>
                    <tr id="row-${ixl}"
                        class="lrow ${row.TEM_FOTO == 'S' ? '' : 'row-sem'} ${row.STATUS == 'S' ? 'row-baix' : ''}"
                        onclick="abrirDetalhe(${ixl});"
                        data-idx="${ixl}"
                        data-foto="${row.TEM_FOTO}"
                        data-status="${row.STATUS}"
                        data-emp="<c:out value='${row.NOMEFANTASIA}'/>"
                        data-cat="<c:out value='${row.CATEGORIA}'/>"
                        data-conta="<c:out value='${row.CONTA}'/>"
                        data-codemp="${row.CODEMP}"
                        data-codprod="${row.CODPROD}"
                        data-codbem="<c:out value='${row.CODBEM}'/>"
                        data-pat="<c:out value='${row.AD_NROPATRIMONIO}'/>"
                        data-descr="<c:out value='${row.DESCRPROD}'/>"
                        data-abrev="<c:out value='${row.DESCRABREV}'/>"
                        data-marca="<c:out value='${row.MARCA}'/>"
                        data-cidade="<c:out value='${row.NOMECID}'/>"
                        data-depto="<c:out value='${row.DEPARTAMENTO}'/>"
                        data-nota="<c:out value='${row.NUMNOTA}'/>"
                        data-dtcompra="<fmt:formatDate value='${row.DTCOMPRA}' pattern='dd/MM/yyyy'/>"
                        data-dtini="<fmt:formatDate value='${row.DTINICIODEP}' pattern='dd/MM/yyyy'/>"
                        data-dtfim="<fmt:formatDate value='${row.DTFIMDEP}' pattern='dd/MM/yyyy'/>"
                        data-dtbaixa="<fmt:formatDate value='${row.DTBAIXA}' pattern='dd/MM/yyyy'/>"
                        data-notabaixa="<c:out value='${row.NUMNOTABAIXA}'/>"
                        data-aquis="${row.VLRAQUISICAO}"
                        data-base="${row.VLRDEP}"
                        data-depmes="${row.DEPMES}"
                        data-deprec="${row.TOTALDEP}"
                        data-saldo="${row.SALDO}"
                        data-taxa="${row.TAXA}">

                        <td class="td-center">
                            <c:choose>
                                <c:when test="${row.TEM_FOTO == 'S'}">
                                    <img data-idx="${ixl}" class="jsfoto mini-thumb" alt="foto"/>
                                </c:when>
                                <c:otherwise>
                                    <div class="mini-none"><i class="fa-solid fa-image"></i></div>
                                </c:otherwise>
                            </c:choose>
                        </td>
                        <td class="td-center">
                            <c:choose>
                                <c:when test="${row.STATUS == 'S'}"><span class="badge-st st-baix">Baixado</span></c:when>
                                <c:when test="${row.TEM_FOTO == 'S'}"><span class="badge-st st-com">Com foto</span></c:when>
                                <c:otherwise><span class="badge-st st-sem">Pendente</span></c:otherwise>
                            </c:choose>
                        </td>
                        <td>
                            <div class="bem-name">${row.DESCRPROD}</div>
                            <div class="bem-sub">
                                <span class="code-chip">${row.CODPROD} / ${row.CODBEM}</span>
                                <c:if test="${not empty row.AD_NROPATRIMONIO}">&nbsp;<i class="fa-solid fa-tag fa-xs"></i> ${row.AD_NROPATRIMONIO}</c:if>
                                <c:if test="${not empty row.MARCA}">&nbsp;-&nbsp;${row.MARCA}</c:if>
                            </div>
                        </td>
                        <td>
                            <div class="bem-name" style="font-weight:600;">${row.DESCRCTA}</div>
                            <div class="bem-sub">${row.CONTA}</div>
                        </td>
                        <td class="text-muted2">${row.NOMEFANTASIA}</td>
                        <td class="text-muted2">${empty row.DEPARTAMENTO ? '' : row.DEPARTAMENTO}</td>
                        <td class="td-center">${empty row.NUMNOTA ? '' : row.NUMNOTA}</td>
                        <td class="td-center"><fmt:formatDate value="${row.DTCOMPRA}"    pattern="dd/MM/yyyy"/></td>
                        <td class="td-center"><fmt:formatDate value="${row.DTINICIODEP}" pattern="dd/MM/yyyy"/></td>
                        <td class="td-right"><fmt:formatNumber value="${row.VLRAQUISICAO}" type="currency"/></td>
                        <td class="td-right text-muted2"><fmt:formatNumber value="${row.VLRDEP}" type="currency"/></td>
                        <td class="td-right text-neg"><fmt:formatNumber value="${row.DEPMES}" type="currency"/></td>
                        <td class="td-right text-neg"><fmt:formatNumber value="${row.TOTALDEP}" type="currency"/></td>
                        <td class="td-right"><fmt:formatNumber value="${row.SALDO}" type="currency"/></td>
                        <td class="td-center"><fmt:formatNumber value="${row.TAXA}" maxFractionDigits="2"/>%</td>
                    </tr>
                    </c:forEach>
                </tbody>
                <tfoot>
                    <tr>
                        <td colspan="9">TOTAL - <span id="footCount">${qtdBens}</span> bens</td>
                        <td class="td-right" id="footAquis"><fmt:formatNumber value="${sumAquis}"  type="currency"/></td>
                        <td class="td-right">&nbsp;</td>
                        <td class="td-right" id="footDepMes"><fmt:formatNumber value="${sumDepMes}" type="currency"/></td>
                        <td class="td-right" id="footDeprec"><fmt:formatNumber value="${sumDeprec}" type="currency"/></td>
                        <td class="td-right" id="footSaldo"><fmt:formatNumber value="${sumSaldo}"  type="currency"/></td>
                        <td>&nbsp;</td>
                    </tr>
                </tfoot>
            </table>
        </div>
        <div class="empty-state" id="emptyLista" style="display:none;">
            <i class="fa-solid fa-magnifying-glass"></i>
            Nenhum bem encontrado com os filtros aplicados.
        </div>
    </div>

</div>

<!-- ============================================================== -->
<!--  MODAL DE DETALHE DO BEM                                       -->
<!-- ============================================================== -->
<div class="modal fade" id="modalBem" tabindex="-1">
    <div class="modal-dialog modal-xl modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="fa-solid fa-clipboard-check"></i> <span id="mTitulo">Detalhe do Bem</span></h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <div class="modal-body">
                <div class="mgrid">
                    <div class="mfoto" id="mFoto"></div>
                    <div class="mdados">

                        <div class="mgroup">
                            <h6><i class="fa-solid fa-box fa-xs"></i> Identificação</h6>
                            <div class="mrow-grid">
                                <div class="mfield"><div class="mlbl">Cód. Produto</div><div class="mval" id="mCodProd"></div></div>
                                <div class="mfield"><div class="mlbl">Cód. Bem</div><div class="mval" id="mCodBem"></div></div>
                                <div class="mfield"><div class="mlbl">Nº Patrimônio</div><div class="mval" id="mPat"></div></div>
                                <div class="mfield wide"><div class="mlbl">Descrição do Produto</div><div class="mval" id="mDescr"></div></div>
                                <div class="mfield half"><div class="mlbl">Descrição Abreviada do Bem</div><div class="mval" id="mAbrev"></div></div>
                                <div class="mfield"><div class="mlbl">Marca</div><div class="mval" id="mMarca"></div></div>
                            </div>
                        </div>

                        <div class="mgroup">
                            <h6><i class="fa-solid fa-building fa-xs"></i> Localização e Conta</h6>
                            <div class="mrow-grid">
                                <div class="mfield half"><div class="mlbl">Empresa</div><div class="mval" id="mEmpresa"></div></div>
                                <div class="mfield"><div class="mlbl">Cidade</div><div class="mval" id="mCidade"></div></div>
                                <div class="mfield half"><div class="mlbl">Conta Contábil</div><div class="mval" id="mConta"></div></div>
                                <div class="mfield"><div class="mlbl">Departamento</div><div class="mval" id="mDepto"></div></div>
                            </div>
                        </div>

                        <div class="mgroup">
                            <h6><i class="fa-solid fa-coins fa-xs"></i> Valores e Depreciação</h6>
                            <div class="mrow-grid">
                                <div class="mfield"><div class="mlbl">Vlr. Aquisição</div><div class="mval" id="mAquis"></div></div>
                                <div class="mfield"><div class="mlbl">Base de Depreciação</div><div class="mval" id="mBase"></div></div>
                                <div class="mfield"><div class="mlbl">Taxa</div><div class="mval" id="mTaxa"></div></div>
                                <div class="mfield"><div class="mlbl">Deprec. no Mês</div><div class="mval" id="mDepMes"></div></div>
                                <div class="mfield"><div class="mlbl">Deprec. Acumulada</div><div class="mval text-neg" id="mDeprec"></div></div>
                                <div class="mfield"><div class="mlbl">Saldo Contábil</div><div class="mval" id="mSaldo"></div></div>
                            </div>
                        </div>

                        <div class="mgroup">
                            <h6><i class="fa-solid fa-calendar-days fa-xs"></i> Datas e Documentos</h6>
                            <div class="mrow-grid">
                                <div class="mfield"><div class="mlbl">Nº Nota de Compra</div><div class="mval" id="mNota"></div></div>
                                <div class="mfield"><div class="mlbl">Dt. Compra</div><div class="mval" id="mDtCompra"></div></div>
                                <div class="mfield"><div class="mlbl">Início Depreciação</div><div class="mval" id="mDtIni"></div></div>
                                <div class="mfield"><div class="mlbl">Fim Depreciação</div><div class="mval" id="mDtFim"></div></div>
                                <div class="mfield"><div class="mlbl">Dt. Baixa</div><div class="mval" id="mDtBaixa"></div></div>
                                <div class="mfield"><div class="mlbl">Nota de Baixa</div><div class="mval" id="mNotaBaixa"></div></div>
                            </div>
                        </div>

                    </div>
                </div>
                <div class="mfoot">
                    <span class="hint">
                        <i class="fa-solid fa-circle-info fa-xs"></i>
                        Painel somente leitura. A foto e a justificativa são mantidas no cadastro do bem (aba Bem) / tela Auditoria Imobilizado.
                    </span>
                    <button type="button" class="btn-refresh" data-bs-dismiss="modal"><i class="fa-solid fa-xmark fa-xs"></i> Fechar</button>
                </div>
            </div>
        </div>
    </div>
</div>

<%--
  =================================================================================
  CABEÇALHO DA EXPORTAÇÃO (mesmas 2 linhas do export padrão do Sankhya)
  =================================================================================
--%>
<%
    /* Usuário logado: "CODUSU - NOMEUSU". Mesma origem usada pelos gadgets nativos. */
    String usuExp = "";
    try {
        AuthenticationInfo authExp = (AuthenticationInfo) session.getAttribute("usuarioLogado");
        if (authExp != null && authExp.getUserID() != null) {
            String nomeExp = (authExp.getUsuVO() != null) ? authExp.getUsuVO().getNOMEUSU() : null;
            usuExp = String.valueOf(authExp.getUserID().intValue()) + (nomeExp != null ? " - " + nomeExp : "");
        }
    } catch (Exception e) {
        usuExp = "";   /* sem usuário na sessão: cabeçalho sai sem o nome, exportação não quebra */
    }

    /* Data de referência (:DTREFERENCIA), já acumulada em ${dtRef} pelo bloco de totais. */
    String dtRefExp = "";
    Object dtRefObj = pageContext.findAttribute("dtRef");
    if (dtRefObj instanceof java.util.Date) {
        dtRefExp = new java.text.SimpleDateFormat("dd/MM/yyyy").format((java.util.Date) dtRefObj);
    } else if (dtRefObj != null) {
        /* fallback: "2023-12-31 00:00:00.0" -> "31/12/2023" */
        String t = dtRefObj.toString();
        if (t.length() >= 10 && t.charAt(4) == '-') {
            dtRefExp = t.substring(8, 10) + "/" + t.substring(5, 7) + "/" + t.substring(0, 4);
        } else {
            dtRefExp = t;
        }
    }

    pageContext.setAttribute("usuExp",   usuExp.replace("\\", "\\\\").replace("'", "\\'"));
    pageContext.setAttribute("dtRefExp", dtRefExp);
%>
<script>
    var EXP_TITULO  = 'Agrisan - Auditoria Imobilizado';
    var EXP_DTREF   = '${dtRefExp}';
    var EXP_USUARIO = '${usuExp}';
</script>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/js/bootstrap.bundle.min.js"></script>
<script>
/* =================================================================
   PAINEL DE IMOBILIZADO - FILTROS, VISÕES, ORDENAÇÃO E MODAL
   ================================================================= */
(function () {

    var linhas   = Array.prototype.slice.call(document.querySelectorAll('#mainTable tbody tr.lrow'));
    var input    = document.getElementById('tblFilter');
    var mselEmp  = document.getElementById('mselEmpresa');
    var mselBtn  = document.getElementById('mselEmpresaBtn');
    var mselTxt  = document.getElementById('mselEmpresaTxt');
    var mselBdg  = document.getElementById('mselEmpresaBadge');
    var mselList = document.getElementById('mselEmpresaList');
    var mselBusca= document.getElementById('mselEmpresaBusca');
    var empsSel  = {};                 /* empresas marcadas; vazio = todas */
    var selCat   = document.getElementById('selCategoria');
    var selSt    = document.getElementById('selStatus');
    var filtroFoto = 'todos';
    var sortState  = {};

    /* -- FORMATAÇÃO -------------------------------------------- */
    function moeda(v) {
        return (isNaN(v) ? 0 : v).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });
    }
    function num(el, attr) { var v = parseFloat(el.getAttribute(attr)); return isNaN(v) ? 0 : v; }

    /* -- CARREGA AS FOTOS (base64 emitido pelo servidor) ------- */
    function pintarFotos(scope) {
        var imgs = (scope || document).querySelectorAll('img.jsfoto');
        Array.prototype.forEach.call(imgs, function (img) {
            if (img.getAttribute('src')) return;
            var b64 = FOTOS[img.getAttribute('data-idx')];
            if (b64) { img.src = 'data:image/jpeg;base64,' + b64; }
            else     { img.style.display = 'none'; }
        });
    }

    /* -- POPULA OS FILTROS DE EMPRESA E CATEGORIA -------------- */
    (function popularSelects() {
        var emps = {}, cats = {};
        linhas.forEach(function (tr) {
            var e = tr.getAttribute('data-emp')  || '';
            var c = tr.getAttribute('data-cat')  || '';
            if (e) { emps[e] = true; }
            if (c) { cats[c] = true; }
        });
        Object.keys(emps).sort().forEach(function (e) {
            var lab = document.createElement('label');
            lab.className = 'msel-item';
            lab.setAttribute('data-emp', e);

            var chk = document.createElement('input');
            chk.type  = 'checkbox';
            chk.value = e;
            chk.addEventListener('change', function () {
                if (this.checked) { empsSel[this.value] = true; }
                else              { delete empsSel[this.value]; }
                rotuloEmpresas();
                aplicar();
            });

            var txt = document.createElement('span');
            txt.textContent = e;
            txt.title = e;

            lab.appendChild(chk);
            lab.appendChild(txt);
            mselList.appendChild(lab);
        });
        var listaCats = Object.keys(cats).sort();
        listaCats.forEach(function (c) {
            var o = document.createElement('option'); o.value = c; o.textContent = c; selCat.appendChild(o);
        });
        document.getElementById('kpiCategorias').textContent = listaCats.length;
    })();

    /* -- ROTULO DO BOTAO DE EMPRESAS --------------------------- */
    function rotuloEmpresas() {
        var sel = Object.keys(empsSel);
        var tot = mselList.querySelectorAll('input[type=checkbox]').length;

        if (sel.length === 0 || sel.length === tot) {
            mselTxt.textContent  = 'Todas as empresas';
            mselBdg.style.display = 'none';
        } else if (sel.length === 1) {
            mselTxt.textContent  = sel[0];
            mselTxt.title        = sel[0];
            mselBdg.style.display = 'none';
        } else {
            mselTxt.textContent  = sel.length + ' empresas selecionadas';
            mselTxt.title        = sel.join(', ');
            mselBdg.textContent  = sel.length;
            mselBdg.style.display = '';
        }
    }

    /* -- APLICA OS FILTROS EM AMBAS AS VISÕES ------------------ */
    function aplicar() {
        var q     = (input.value || '').toLowerCase().trim();
        var fEmps = Object.keys(empsSel);
        var usaEmp = fEmps.length > 0 &&
                     fEmps.length < mselList.querySelectorAll('input[type=checkbox]').length;
        var fCat  = selCat.value;
        var fSt   = selSt.value;

        var vis = 0, com = 0, sem = 0, baix = 0;
        var sAq = 0, sDep = 0, sSal = 0, sDepMes = 0;
        var cats = {};

        linhas.forEach(function (tr) {
            var ok = true;

            if (q && tr.textContent.toLowerCase().indexOf(q) < 0) ok = false;
            if (ok && filtroFoto === 'com' && tr.getAttribute('data-foto') !== 'S') ok = false;
            if (ok && filtroFoto === 'sem' && tr.getAttribute('data-foto') === 'S') ok = false;
            if (ok && usaEmp && empsSel[tr.getAttribute('data-emp') || ''] !== true) ok = false;
            if (ok && fCat && tr.getAttribute('data-cat')    !== fCat) ok = false;
            if (ok && fSt  && tr.getAttribute('data-status') !== fSt)  ok = false;

            var idx  = tr.getAttribute('data-idx');
            var card = document.getElementById('card-' + idx);

            tr.style.display = ok ? '' : 'none';
            if (card) card.style.display = ok ? '' : 'none';

            if (ok) {
                vis++;
                if (tr.getAttribute('data-foto')   === 'S') com++;  else sem++;
                if (tr.getAttribute('data-status') === 'S') baix++;
                sAq  += num(tr, 'data-aquis');
                sDep += num(tr, 'data-deprec');
                sDepMes += num(tr, 'data-depmes');
                sSal += num(tr, 'data-saldo');
                cats[tr.getAttribute('data-cat') || ''] = true;
            }
        });

        var perc     = vis > 0 ? (com * 100) / vis : 0;
        var percDep  = sAq > 0 ? (sDep * 100) / sAq : 0;

        /* KPIs */
        document.getElementById('kpiTotal').textContent       = vis;
        document.getElementById('kpiComFoto').textContent     = com;
        document.getElementById('kpiComFotoBase').textContent = vis;
        document.getElementById('kpiSemFoto').textContent     = sem;
        document.getElementById('kpiSemFoto').className       = 'kpi-value ' + (sem > 0 ? 'text-neg' : 'text-pos');
        document.getElementById('kpiBaixados').textContent    = baix;
        document.getElementById('kpiCategorias').textContent  = Object.keys(cats).length;
        document.getElementById('kpiAquis').textContent       = moeda(sAq);
        document.getElementById('kpiAquisMedio').textContent  = moeda(vis > 0 ? sAq / vis : 0) + ' / bem';
        document.getElementById('kpiDeprec').textContent      = moeda(sDep);
        document.getElementById('kpiSaldo').textContent       = moeda(sSal);

        var pill = document.getElementById('kpiCoberturaPill');
        pill.textContent = perc.toFixed(1).replace('.', ',') + '% dos bens já fotografados';
        pill.className   = 'kpi-pill ' + (perc < 33 ? 'pill-red' : perc < 66 ? 'pill-yellow' : 'pill-green');
        document.getElementById('kpiCoberturaBar').style.width = perc + '%';

        document.getElementById('kpiDeprecPerc').textContent = percDep.toFixed(1).replace('.', ',') + '% do valor de aquisição';
        document.getElementById('kpiDeprecBar').style.width  = (percDep > 100 ? 100 : percDep) + '%';

        /* Cabeçalhos e rodapé */
        document.getElementById('countVisivel').textContent = vis;
        document.getElementById('chipCom').textContent      = com;
        document.getElementById('chipSem').textContent      = sem;
        document.getElementById('footCount').textContent    = vis;
        document.getElementById('footAquis').textContent    = moeda(sAq);
        document.getElementById('footDepMes').textContent   = moeda(sDepMes);
        document.getElementById('footDeprec').textContent   = moeda(sDep);
        document.getElementById('footSaldo').textContent    = moeda(sSal);
        document.getElementById('subEscopo').textContent    = vis + ' bens no escopo';

        document.getElementById('emptyGrade').style.display = vis === 0 ? '' : 'none';
        document.getElementById('emptyLista').style.display = vis === 0 ? '' : 'none';
        document.getElementById('mainTable').style.display  = vis === 0 ? 'none' : '';
    }

    /* -- EVENTOS DE FILTRO ------------------------------------- */
    input.addEventListener('input', aplicar);
    selCat.addEventListener('change', aplicar);
    selSt.addEventListener('change', aplicar);

    /* -- DROPDOWN DE MULTIPLAS EMPRESAS ------------------------ */
    mselBtn.addEventListener('click', function (ev) {
        ev.stopPropagation();
        mselEmp.classList.toggle('open');
        if (mselEmp.classList.contains('open')) { mselBusca.focus(); }
    });

    /* mantem o painel aberto ao clicar dentro dele */
    document.getElementById('mselEmpresaPop').addEventListener('click', function (ev) {
        ev.stopPropagation();
    });

    document.addEventListener('click', function () { mselEmp.classList.remove('open'); });
    document.addEventListener('keydown', function (ev) {
        if (ev.key === 'Escape') { mselEmp.classList.remove('open'); }
    });

    /* busca dentro da lista de empresas */
    mselBusca.addEventListener('input', function () {
        var t = (this.value || '').toLowerCase().trim();
        var achou = 0;
        Array.prototype.forEach.call(mselList.querySelectorAll('.msel-item'), function (it) {
            var vis = !t || (it.getAttribute('data-emp') || '').toLowerCase().indexOf(t) >= 0;
            it.style.display = vis ? '' : 'none';
            if (vis) achou++;
        });
        var aviso = document.getElementById('mselEmpresaVazio');
        if (!achou && !aviso) {
            aviso = document.createElement('div');
            aviso.id = 'mselEmpresaVazio';
            aviso.className = 'msel-vazio';
            aviso.textContent = 'Nenhuma empresa encontrada.';
            mselList.appendChild(aviso);
        } else if (aviso) {
            aviso.style.display = achou ? 'none' : '';
        }
    });

    /* marcar todas / limpar - agem apenas sobre as empresas visiveis na busca */
    document.querySelectorAll('#mselEmpresaPop .msel-acts button').forEach(function (b) {
        b.addEventListener('click', function () {
            var marcar = this.getAttribute('data-act') === 'all';
            Array.prototype.forEach.call(mselList.querySelectorAll('.msel-item'), function (it) {
                if (it.style.display === 'none') return;
                var chk = it.querySelector('input[type=checkbox]');
                chk.checked = marcar;
                if (marcar) { empsSel[chk.value] = true; } else { delete empsSel[chk.value]; }
            });
            rotuloEmpresas();
            aplicar();
        });
    });

    document.querySelectorAll('#segFoto button').forEach(function (b) {
        b.addEventListener('click', function () {
            document.querySelectorAll('#segFoto button').forEach(function (x) { x.classList.remove('active'); });
            this.classList.add('active');
            filtroFoto = this.getAttribute('data-f');
            aplicar();
        });
    });

    window.setFiltroFoto = function (f) {
        var alvo = document.querySelector('#segFoto button[data-f="' + f + '"]');
        if (alvo) alvo.click();
        window.scrollTo({ top: document.querySelector('.section-card').offsetTop - 20, behavior: 'smooth' });
    };

    /* -- ALTERNÂNCIA GRADE / LISTA ----------------------------- */
    document.querySelectorAll('#segView button').forEach(function (b) {
        b.addEventListener('click', function () {
            document.querySelectorAll('#segView button').forEach(function (x) { x.classList.remove('active'); });
            this.classList.add('active');
            var v = this.getAttribute('data-v');
            document.getElementById('viewGrade').style.display = (v === 'grade') ? '' : 'none';
            document.getElementById('viewLista').style.display = (v === 'lista') ? '' : 'none';
            if (v === 'lista') pintarFotos(document.getElementById('viewLista'));
        });
    });

    /* -- ORDENAÇÃO DA LISTA ------------------------------------ */
    function parseBR(str) {
        var s = str.replace(/[^\d,.\-]/g, '').replace(/\./g, '').replace(',', '.');
        return parseFloat(s);
    }
    var table = document.getElementById('mainTable');
    var tbody = table.querySelector('tbody');

    table.querySelectorAll('th.sortable').forEach(function (th) {
        th.addEventListener('click', function () {
            var col = parseInt(this.getAttribute('data-col'));
            var asc = sortState.col === col ? !sortState.asc : true;
            sortState = { col: col, asc: asc };

            table.querySelectorAll('th.sortable').forEach(function (t) {
                t.classList.remove('sort-asc', 'sort-desc');
                t.querySelector('.sort-icon').className = 'sort-icon fa-solid fa-sort';
            });
            this.classList.add(asc ? 'sort-asc' : 'sort-desc');
            this.querySelector('.sort-icon').className = 'sort-icon fa-solid ' + (asc ? 'fa-sort-up' : 'fa-sort-down');

            var rows = Array.prototype.slice.call(tbody.rows);
            rows.sort(function (a, b) {
                var av = a.cells[col] ? a.cells[col].textContent.trim() : '';
                var bv = b.cells[col] ? b.cells[col].textContent.trim() : '';
                var an = parseBR(av), bn = parseBR(bv);
                if (!isNaN(an) && !isNaN(bn)) return asc ? an - bn : bn - an;
                return asc
                    ? av.localeCompare(bv, 'pt-BR', { sensitivity: 'base' })
                    : bv.localeCompare(av, 'pt-BR', { sensitivity: 'base' });
            });
            rows.forEach(function (r) { tbody.appendChild(r); });
        });
    });

    /* -- MODAL DE DETALHE -------------------------------------- */
    var modalObj = null;
    function txt(v) { return (v === null || v === undefined || v === '') ? '' : v; }
    function set(id, v) { document.getElementById(id).textContent = txt(v); }

    window.abrirDetalhe = function (idx) {
        var tr = document.getElementById('row-' + idx);
        if (!tr) return;

        set('mTitulo',  tr.getAttribute('data-descr') + '  -  Bem ' + tr.getAttribute('data-codbem'));
        set('mCodProd', tr.getAttribute('data-codprod'));
        set('mCodBem',  tr.getAttribute('data-codbem'));
        set('mPat',     tr.getAttribute('data-pat'));
        set('mDescr',   tr.getAttribute('data-descr'));
        set('mAbrev',   tr.getAttribute('data-abrev'));
        set('mMarca',   tr.getAttribute('data-marca'));
        set('mEmpresa', tr.getAttribute('data-codemp') + ' - ' + tr.getAttribute('data-emp'));
        set('mCidade',  tr.getAttribute('data-cidade'));
        set('mConta',   tr.getAttribute('data-conta') + '  -  ' + tr.getAttribute('data-cat'));
        set('mDepto',   tr.getAttribute('data-depto'));

        set('mAquis',  moeda(num(tr, 'data-aquis')));
        set('mBase',   moeda(num(tr, 'data-base')));
        set('mTaxa',   num(tr, 'data-taxa').toLocaleString('pt-BR', { maximumFractionDigits: 2 }) + '%');
        set('mDepMes', moeda(num(tr, 'data-depmes')));
        set('mDeprec', moeda(num(tr, 'data-deprec')));
        set('mSaldo',  moeda(num(tr, 'data-saldo')));

        set('mNota',      tr.getAttribute('data-nota'));
        set('mDtCompra',  tr.getAttribute('data-dtcompra'));
        set('mDtIni',     tr.getAttribute('data-dtini'));
        set('mDtFim',     tr.getAttribute('data-dtfim'));
        set('mDtBaixa',   tr.getAttribute('data-dtbaixa'));
        set('mNotaBaixa', tr.getAttribute('data-notabaixa'));

        var box = document.getElementById('mFoto');
        var b64 = FOTOS[idx];
        if (b64) {
            box.innerHTML = '<img alt="Foto do bem" src="data:image/jpeg;base64,' + b64 + '"/>';
        } else {
            box.innerHTML = '<div class="no-photo"><i class="fa-solid fa-camera-rotate"></i>' +
                            'Bem ainda sem foto cadastrada<br><span style="font-weight:500;">Cadastrar em: Produto &gt; aba Bem</span></div>';
        }

        if (!modalObj) { modalObj = new bootstrap.Modal(document.getElementById('modalBem')); }
        modalObj.show();
    };

    /* -- EXPORTAR A VISÃO EM LISTA (CSV para Excel) ------------- */
    var COLS = [
        { t: 'Situação',        f: function (r) { return r.getAttribute('data-status') === 'S' ? 'Baixado' : 'Em atividade'; } },
        { t: 'Tem foto',        f: function (r) { return r.getAttribute('data-foto')   === 'S' ? 'Sim' : 'Não'; } },
        { t: 'Cód. Empresa',    a: 'data-codemp' },
        { t: 'Empresa',         a: 'data-emp' },
        { t: 'Conta Contábil',  a: 'data-conta' },
        { t: 'Descr. Conta',    a: 'data-cat' },
        { t: 'Cód. Produto',    a: 'data-codprod' },
        { t: 'Descrição',       a: 'data-descr' },
        { t: 'Descr. Abrev.',   a: 'data-abrev' },
        { t: 'Marca',           a: 'data-marca' },
        { t: 'Nº Patrimônio',   a: 'data-pat' },
        { t: 'Cód. Bem',        a: 'data-codbem' },
        { t: 'Cidade',          a: 'data-cidade' },
        { t: 'Departamento',    a: 'data-depto' },
        { t: 'Nº Nota',         a: 'data-nota' },
        { t: 'Dt. Compra',      a: 'data-dtcompra' },
        { t: 'Dt. Início Dep.', a: 'data-dtini' },
        { t: 'Dt. Fim Dep.',    a: 'data-dtfim' },
        { t: 'Vlr. Aquisição',  a: 'data-aquis',  n: true },
        { t: 'Base Deprec.',    a: 'data-base',   n: true },
        { t: 'Deprec. no Mês',  a: 'data-depmes', n: true },
        { t: 'Deprec. Acum.',   a: 'data-deprec', n: true },
        { t: 'Saldo',           a: 'data-saldo',  n: true },
        { t: 'Taxa (%)',        a: 'data-taxa',   n: true },
        { t: 'Dt. Baixa',       a: 'data-dtbaixa' },
        { t: 'Nota de Baixa',   a: 'data-notabaixa' }
    ];

    function csvCampo(v) {
        v = (v === null || v === undefined) ? '' : String(v);
        return (v.indexOf(';') >= 0 || v.indexOf('"') >= 0 || v.indexOf('\n') >= 0)
            ? '"' + v.replace(/"/g, '""') + '"'
            : v;
    }

    document.getElementById('btnExport').addEventListener('click', function () {
        /* ordem atual do tbody: respeita a ordenacao e os filtros da tela */
        var visiveis = Array.prototype.slice.call(tbody.rows).filter(function (r) {
            return r.style.display !== 'none';
        });

        if (!visiveis.length) { alert('Nao ha bens na tela para exportar.'); return; }

        /* Duas linhas de cabecalho, iguais as do export padrao do Sankhya */
        var ag = function (n) { return (n < 10 ? '0' : '') + n; };
        var ho = new Date();
        var emissao = ag(ho.getDate()) + '/' + ag(ho.getMonth() + 1) + '/' + ho.getFullYear() +
                      ' ' + ag(ho.getHours()) + ':' + ag(ho.getMinutes()) + ':' + ag(ho.getSeconds());

        /* Toda linha precisa ter COLS.length campos: uma linha mais curta faz o
           Excel/LibreOffice errar a deteccao do delimitador e jogar tudo numa coluna. */
        function linhaCsv(campos) {
            var c = campos.slice(0, COLS.length);
            while (c.length < COLS.length) { c.push(''); }
            return c.map(csvCampo).join(';');
        }

        var linhas = [
            linhaCsv([ EXP_TITULO + (EXP_DTREF ? ' ' + EXP_DTREF : '') ]),
            linhaCsv([ 'Emissão:' + emissao,
                       'Total de registros:' + visiveis.length,
                       'Usuário: ' + EXP_USUARIO ]),
            linhaCsv(COLS.map(function (c) { return c.t; }))
        ];

        visiveis.forEach(function (r) {
            linhas.push(COLS.map(function (c) {
                var v = c.f ? c.f(r) : (r.getAttribute(c.a) || '');
                if (c.n) {
                    var x = parseFloat(v);
                    v = isNaN(x) ? '' : x.toFixed(2).replace('.', ',');   /* numero no padrao pt-BR */
                }
                return csvCampo(v);
            }).join(';'));
        });

        var nome = 'imobilizado_' + EXP_DTREF.replace(/\D/g, '') + '_' + visiveis.length + 'bens.csv';

        /* BOM + UTF-8 para o Excel abrir com os acentos corretos */
        var blob = new Blob([String.fromCharCode(0xFEFF) + linhas.join('\r\n')], { type: 'text/csv;charset=utf-8;' });
        var url  = URL.createObjectURL(blob);
        var a    = document.createElement('a');
        a.href = url;
        a.download = nome;
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
    });

    /* -- INICIALIZAÇÃO ----------------------------------------- */
    if (EXP_DTREF) { document.getElementById('subDtRef').textContent = ' - referência ' + EXP_DTREF; }
    pintarFotos(document.getElementById('viewGrade'));
    rotuloEmpresas();
    aplicar();

})();
</script>
</body>
</html>
