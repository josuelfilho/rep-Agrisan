<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isELIgnored="false"%>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Divergências de Inventário</title>
<snk:load/>
<!--
  DASHBOARD HTML5 - DIVERGENCIAS DE INVENTARIO: COPIA DE ESTOQUE x CONTAGEM 1 x CONTAGEM N (AGRISAN)
  REGRAS (CONFERIDAS NO mgeinv-model.jar):
  - TGFCTE GUARDA A COPIA E AS CONTAGENS, CHAVE: DTCONTAGEM + CODEMP + CODLOCAL + CODPROD + CONTROLE + CODVOL + CODPARC + TIPO + SEQUENCIA
  - CopiaEstoqueSPBean.executarCopia (CopiaEstoqueHelper): GRAVA A COPIA COM SEQUENCIA = 1 (O SISTEMA TRATA SEQUENCIA <= 1 COMO COPIA)
  - ContagemEstoqueSPBean: CONTAGENS SAO SEQUENCIA > 1, NROCONTAGEM = SEQUENCIA - 1 (SEQ 2 = CONTAGEM 1, SEQ 3 = CONTAGEM 2...)
    contagemJaExiste = SELECT 1 FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA = :SEQUENCIA
  - A QUANTIDADE VALIDA DO ITEM E A DA MAIOR SEQUENCIA CONTADA (COLUNA "ULTIMA")
  USO:
  - ESCOLHER O ANO (SO ANOS QUE TEM COPIA), O INVENTARIO DO ANO (EMPRESA + DATA) E O QUE COMPARAR (BASE x ALVO). PADRAO: COPIA x ULTIMA CONTAGEM
  - CARTOES DO TOPO FILTRAM A LISTA (DIVERGENCIAS, SOBRAS, FALTAS, NAO CONTADOS...)
  - CLIQUE NO TITULO DA COLUNA ORDENA; "EXPORTAR" GERA CSV PARA EXCEL
  OBS: NAO USAR TEMPLATE LITERALS COM CIFRAO+CHAVE NO JS (O JSP INTERPRETA COMO EL).
  OBS: O SANKHYA ENTREGA A PAGINA EM LATIN-1: SIMBOLOS FORA DELE (TRACO LONGO, SETAS...) VIRAM "?". USAR ENTIDADES HTML (&mdash; &#9650;).
-->
<!-- FONTE INTER (GOOGLE FONTS). SEM INTERNET/BLOQUEADA, CAI PARA SEGOE UI VARIABLE / SEGOE UI -->
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
  :root{
    --bg:#f3f5f8; --card:#ffffff; --line:#e4e8ee; --line-soft:#eef1f5;
    --text:#1d2633; --muted:#6b7686; --muted-2:#97a1af;
    /* PALETA REDUZIDA: VERDE DA MARCA (CONFERE/DESTAQUES), VERMELHO (FALTA), AMBAR (SOBRA) E CINZAS */
    --primary:#0f7b6c; --primary-50:#e7f4f1;
    --warn:#b45309; --warn-50:#fdf3e2; --err:#c0262d; --err-50:#fdecec;
    --hover:#f6f9fb; --radius:12px;
    --shadow:0 1px 2px rgba(16,24,40,.05),0 1px 3px rgba(16,24,40,.07);
    --font:"Inter","Segoe UI Variable Text","Segoe UI",Roboto,"Helvetica Neue",Arial,sans-serif;
  }
  *{box-sizing:border-box}
  html,body{height:100%}
  body{margin:0;background:var(--bg);color:var(--text);font:12px/1.4 var(--font);-webkit-font-smoothing:antialiased;
    font-variant-numeric:tabular-nums;font-feature-settings:"tnum","cv11"}
  button,input,select{font:inherit;color:inherit}
  .app{min-height:100%;padding:8px 10px 10px;display:flex;flex-direction:column;gap:8px}

  /* CABECALHO */
  .hero{position:relative;overflow:hidden;border-radius:12px;padding:8px 12px;color:#fff;
    background:linear-gradient(120deg,#014530 0%,#03583c 50%,#0b7a4f 100%);box-shadow:var(--shadow);border-bottom:3px solid #f26b0f;
    display:flex;flex-wrap:wrap;align-items:center;gap:8px 14px}
  .hero:before{content:"";position:absolute;border-radius:50%;background:rgba(255,255,255,.06);pointer-events:none;width:200px;height:200px;right:-50px;top:-120px}
  .hero .logo{width:40px;height:40px;border-radius:10px;flex:none;display:block;position:relative;box-shadow:0 0 0 2px rgba(255,255,255,.18),0 2px 6px rgba(0,0,0,.25)}
  .hero .ttl{flex:1;min-width:180px;position:relative}
  .hero h1{margin:0;font-size:17px;font-weight:700;line-height:1.2}
  .hero p{margin:1px 0 0;opacity:.85;font-size:12px}
  .ctl{display:flex;flex-wrap:wrap;align-items:flex-end;gap:8px;position:relative}
  .fld{display:flex;flex-direction:column;gap:2px}
  .fld span{font-size:10px;font-weight:700;letter-spacing:.06em;text-transform:uppercase;opacity:.8}
  .fld select{height:30px;border:0;border-radius:8px;padding:0 8px;background:#fff;color:var(--text);font-size:12.5px;max-width:280px}
  .fld select:focus{outline:none;box-shadow:0 0 0 3px rgba(255,255,255,.45)}
  .x{align-self:flex-end;padding-bottom:7px;font-weight:700;opacity:.8}
  .hbtn{height:30px;border:1px solid rgba(255,255,255,.35);border-radius:8px;background:rgba(255,255,255,.12);color:#fff;padding:0 11px;cursor:pointer;
    display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12.5px}
  .hbtn:hover{background:rgba(255,255,255,.22)}
  .hbtn svg{width:15px;height:15px}

  /* CARTOES DE RESUMO (TAMBEM SAO FILTROS) */
  /* CARTOES DE RESUMO: VISUAL LIMPO, PONTO COLORIDO NO ROTULO, NUMERO EM DESTAQUE */
  .kpis{display:grid;grid-template-columns:repeat(auto-fit,minmax(128px,1fr));gap:8px}
  .kpi{position:relative;text-align:left;cursor:pointer;background:var(--card);border:1px solid var(--line);border-radius:12px;
    padding:9px 12px 8px;transition:border-color .15s,box-shadow .15s,background .15s}
  .kpi:hover{border-color:#cfd6df;box-shadow:0 4px 14px -6px rgba(16,24,40,.16)}
  .kpi:focus-visible{outline:2px solid var(--primary);outline-offset:2px}
  .kpi[aria-pressed=true]{background:var(--primary-50);border-color:var(--primary);box-shadow:0 0 0 1px var(--primary) inset}
  .kpi .l{display:flex;align-items:center;gap:6px;font-size:11px;font-weight:500;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .kpi .l:before{content:"";flex:none;width:7px;height:7px;border-radius:50%;background:var(--c)}
  .kpi .v{display:block;margin-top:3px;font-size:20px;font-weight:650;letter-spacing:-.02em;line-height:1.15;color:var(--text)}
  .kpi .s{display:block;margin-top:1px;font-size:10.5px;color:var(--muted-2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}

  /* BARRA DA LISTA: CAMPOS SEM BORDA EM FUNDO CINZA CLARO */
  .panel{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);display:flex;flex-direction:column;min-height:0;flex:1;overflow:hidden}
  .bar{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid var(--line-soft)}
  .search{position:relative;flex:1 1 240px;max-width:340px}
  .search svg{position:absolute;left:10px;top:50%;width:14px;height:14px;transform:translateY(-50%);color:var(--muted-2);pointer-events:none}
  .search input{width:100%;height:32px;border:1px solid transparent;border-radius:9px;padding:0 10px 0 31px;background:#f3f5f8;font-size:12px}
  .search input::placeholder{color:var(--muted-2)}
  .search input:focus,.bar select:focus{outline:none;background:#fff;border-color:var(--primary);box-shadow:0 0 0 3px var(--primary-50)}
  .bar select{height:32px;border:1px solid transparent;border-radius:9px;padding:0 8px;background:#f3f5f8;max-width:240px;font-size:12px}
  .bar .info{margin-left:auto;color:var(--muted);font-size:11.5px;font-weight:500}
  .btn{height:32px;border:1px solid var(--line);background:#fff;border-radius:9px;padding:0 12px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12px}
  .btn:hover{background:var(--primary-50);border-color:var(--primary);color:var(--primary)}
  .btn svg{width:14px;height:14px}

  /* TABELA: COMPACTA, SEM ZEBRA, LINHAS FINAS */
  .wrap{overflow:auto;flex:1;min-height:240px;position:relative}
  table{border-collapse:separate;border-spacing:0;width:100%;font-size:11px}
  th,td{padding:5px 10px;border-bottom:1px solid #f0f2f5;white-space:nowrap;text-align:left;vertical-align:middle;line-height:1.3}
  thead th{position:sticky;top:0;z-index:3;background:#fff;font-size:10px;font-weight:600;color:var(--muted);letter-spacing:.02em;
    cursor:pointer;user-select:none;border-bottom:1px solid var(--line);padding-top:8px;padding-bottom:8px}
  thead th:hover{color:var(--text)}
  th .ar{color:var(--primary);margin-left:4px;font-size:8px}
  th .hb{display:inline-block;margin-left:5px;padding:0 5px;border-radius:4px;font-size:9px;font-weight:600;letter-spacing:.03em;vertical-align:1px;background:#eef1f5;color:var(--muted)}
  th.alvo .hb{background:var(--primary);color:#fff}
  th.n,td.n{text-align:right}
  th.alvo{color:var(--primary)}
  th.sep,td.sep{border-left:1px solid #f0f2f5}
  tbody td.alvo{background:rgba(15,123,108,.045);font-weight:600}
  tbody tr:hover td{background:#f4f8f7}
  tbody tr:hover td.alvo{background:#e9f3f0}
  /* FAIXA FINA DA SITUACAO NA PRIMEIRA COLUNA */
  tbody tr td:first-child{box-shadow:inset 2px 0 0 var(--c)}
  /* COLUNA PRODUTO FIXA NA ROLAGEM HORIZONTAL */
  th.fix,td.fix{position:sticky;left:0;z-index:1;background:#fff}
  thead th.fix{z-index:4}
  /* PRODUTO E LOCAL EM DUAS LINHAS NO MAXIMO (RETICENCIAS NO QUE NAO COUBER) */
  .prod,.loc{display:flex;flex-direction:column;min-width:0}
  .prod{width:340px;max-width:340px}
  .loc{max-width:200px}
  .prod b,.loc span,.prod small,.loc small{overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  .prod b{font-weight:500;color:var(--text)}
  .prod small,.loc small{color:var(--muted-2);font-size:10px}
  .cd{color:var(--muted-2);font-weight:400;margin-right:6px}
  .chip{display:inline-block;font-size:10.5px;font-weight:500;color:var(--text);background:#f1f3f6;border-radius:5px;padding:1px 6px}
  .nil{color:#c3c9d2}
  .q{display:inline-block;min-width:36px;padding:1px 5px;border-radius:5px}
  .q.dif{font-weight:600;background:#f1f3f6;color:var(--text)}
  .dp{font-weight:600}
  .dp.pos{color:var(--warn)}
  .dp.neg{color:var(--err)}
  /* SITUACAO: TEXTO EM DESTAQUE NA COR DA SITUACAO, COM PONTO */
  .st{display:inline-flex;align-items:center;gap:6px;font-size:10px;font-weight:700;letter-spacing:.05em;text-transform:uppercase;color:var(--c)}
  .st:before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
  .rec{margin-left:8px;font-size:10px;font-weight:500;color:var(--muted)}
  .empty{padding:48px 10px;text-align:center;color:var(--muted)}
  .empty b{display:block;color:var(--text);font-size:14px;margin-bottom:4px}
  .more{padding:8px;text-align:center;color:var(--muted);font-size:12px;border-top:1px solid var(--line-soft)}
  .loading{position:absolute;inset:0;background:rgba(255,255,255,.65);display:none;align-items:center;justify-content:center;z-index:5}
  .loading.on{display:flex}
  .spin{width:28px;height:28px;border-radius:50%;border:3px solid var(--primary-50);border-top-color:var(--primary);animation:sp 0.8s linear infinite}
  @keyframes sp{to{transform:rotate(360deg)}}

  .foot{text-align:center;font-size:10.5px;color:var(--muted-2)}
  .foot a{color:inherit;cursor:pointer;text-decoration:underline}
  .toast{position:fixed;left:50%;bottom:18px;transform:translate(-50%,20px);background:#1f2937;color:#fff;padding:9px 14px;border-radius:9px;
    font-size:12px;box-shadow:0 10px 25px rgba(0,0,0,.25);opacity:0;pointer-events:none;transition:all .2s;max-width:90vw;z-index:50}
  .toast.show{opacity:1;transform:translate(-50%,0)}
  .toast.err{background:var(--err)}
  .ov{position:fixed;inset:0;background:rgba(15,23,42,.45);display:none;align-items:center;justify-content:center;z-index:40;padding:16px}
  .ov.open{display:flex}
  .modal{background:#fff;border-radius:12px;width:min(900px,100%);padding:14px;display:flex;flex-direction:column;gap:8px}
  .modal textarea{width:100%;height:55vh;font:11.5px/1.4 Consolas,"Courier New",monospace;border:1px solid var(--line);border-radius:8px;padding:10px}

  @media (max-width:640px){
    .app{padding:6px}
    .hero p{display:none}
    .fld select{max-width:100%}
    .bar .info{margin-left:0;width:100%}
  }
  @media (prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
</style>
</head>
<body>
<div class="app">
  <header class="hero">
    <img class="logo" src="data:image/png;base64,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" alt="Agrisan" width="64" height="64">
    <div class="ttl">
      <h1>Divergências de Inventário</h1>
      <p id="sub">Cópia de estoque x contagens</p>
    </div>
    <div class="ctl">
      <label class="fld"><span>Ano</span><select id="ano" aria-label="Ano da cópia"></select></label>
      <label class="fld"><span>Inventário</span><select id="inv" aria-label="Inventário"></select></label>
      <label class="fld"><span>Base</span><select id="base" aria-label="Base da comparação"></select></label>
      <span class="x">x</span>
      <label class="fld"><span>Comparar com</span><select id="alvo" aria-label="Comparar com"></select></label>
      <button class="hbtn" id="btnAtu" type="button" title="Recarregar">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.6-6.4"/><path d="M21 4v5h-5"/></svg>Atualizar
      </button>
    </div>
  </header>

  <section class="kpis" id="kpis" aria-label="Resumo"></section>

  <section class="panel">
    <div class="bar">
      <label class="search">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>
        <input id="q" type="search" placeholder="Produto, código, controle, grupo..." autocomplete="off" aria-label="Buscar produto">
      </label>
      <select id="loc" aria-label="Local"></select>
      <span class="info" id="info"></span>
      <button class="btn" id="btnExp" type="button">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v12M7 10l5 5 5-5M5 21h14"/></svg>Exportar
      </button>
    </div>
    <div class="wrap" id="wrap">
      <div id="tbl"></div>
      <div class="loading" id="load"><div class="spin"></div></div>
    </div>
  </section>

  <div class="foot">Cópia = SEQUENCIA 1 · Contagem N = SEQUENCIA N+1 (TGFCTE) · Última = maior contagem do item · <a id="lnkDiag">ver retorno das consultas</a></div>
</div>

<div class="ov" id="ov"><div class="modal">
  <b>Retorno das consultas (diagnóstico)</b>
  <textarea id="diagTxt" readonly></textarea>
  <div><button class="btn" id="diagFechar" type="button">Fechar</button></div>
</div></div>
<div class="toast" id="toast" role="status" aria-live="polite"></div>

<script>
(function(){
  'use strict';

  /* =========================================================================
     CONFIGURACAO
     ========================================================================= */
  var CFG = {
    MAX_CONT: 10,       //MAXIMO DE CONTAGENS EXIBIDAS COMO COLUNA
    MAX_LINHAS: 20000,  //MAXIMO DE ITENS LIDOS DO BANCO
    MAX_TELA: 1500,     //MAXIMO DE LINHAS DESENHADAS NA TABELA (EXPORTAR LEVA TODAS)
    FONTE: 'auto'       //'auto' | 'executeQuery' | 'dbexplorer'
  };

  /* =========================================================================
     CONSULTAS (ORACLE)
     ========================================================================= */
  var SQL = {
    //ANOS QUE TEM COPIA DE ESTOQUE (SEQUENCIA <= 1), DO MAIS RECENTE PARA O MAIS ANTIGO
    anos: function(){
      return "SELECT EXTRACT(YEAR FROM CTE.DTCONTAGEM) AS ANO, COUNT(DISTINCT CTE.CODEMP || '-' || TO_CHAR(CTE.DTCONTAGEM, 'YYYYMMDD')) AS QTDINV\n"
        + "  FROM TGFCTE CTE\n"
        + " WHERE CTE.SEQUENCIA <= 1\n"
        + " GROUP BY EXTRACT(YEAR FROM CTE.DTCONTAGEM)\n"
        + " ORDER BY 1 DESC";
    },

    //INVENTARIOS DO ANO: EMPRESA + DATA, ITENS NA COPIA E QUANTIDADE DE CONTAGENS
    inventarios: function(ano){
      var a = int(ano);
      return "SELECT * FROM (\n"
        + "SELECT CTE.CODEMP, EMP.NOMEFANTASIA,\n"
        + "       TO_CHAR(CTE.DTCONTAGEM, 'YYYYMMDDHH24MISS') AS DTKEY,\n"
        + "       TO_CHAR(CTE.DTCONTAGEM, 'DD/MM/YYYY') AS DTCONTAGEM,\n"
        + "       SUM(CASE WHEN CTE.SEQUENCIA <= 1 THEN 1 ELSE 0 END) AS ITENSCOPIA,\n"
        + "       NVL(MAX(CASE WHEN CTE.SEQUENCIA > 1 THEN CTE.SEQUENCIA END) - 1, 0) AS QTDCONT\n"
        + "  FROM TGFCTE CTE\n"
        + "  LEFT JOIN TSIEMP EMP ON EMP.CODEMP = CTE.CODEMP\n"
        + " WHERE CTE.DTCONTAGEM >= TO_DATE('01/01/" + a + "', 'DD/MM/YYYY')\n"
        + "   AND CTE.DTCONTAGEM < TO_DATE('01/01/" + (a + 1) + "', 'DD/MM/YYYY')\n"
        + " GROUP BY CTE.CODEMP, EMP.NOMEFANTASIA, CTE.DTCONTAGEM\n"
        + " ORDER BY CTE.DTCONTAGEM DESC, CTE.CODEMP\n"
        + ") WHERE ROWNUM <= 300";
    },

    //UMA LINHA POR ITEM (LOCAL + PRODUTO + CONTROLE + TIPO + PARCEIRO + VOLUME) COM A COPIA E CADA CONTAGEM EM COLUNA
    itens: function(inv){
      var n = Math.min(int(inv.QTDCONT), CFG.MAX_CONT), cols = '';
      for(var k = 1; k <= n; k++){
        cols += ",\n         SUM(CASE WHEN CTE.SEQUENCIA = " + (k + 1) + " THEN CTE.QTDEST END) AS C" + k;
      }
      return "SELECT * FROM (\n"
        + "SELECT X.*, PRO.DESCRPROD, PRO.REFERENCIA, PRO.CODGRUPOPROD, GRU.DESCRGRUPOPROD, LOC.DESCRLOCAL, PAR.NOMEPARC\n"
        + "  FROM (\n"
        + "  SELECT CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE, CTE.TIPO, CTE.CODPARC, CTE.CODVOL,\n"
        + "         SUM(CASE WHEN CTE.SEQUENCIA <= 1 THEN CTE.QTDEST END) AS QCOPIA,\n"
        + "         NVL(MAX(CASE WHEN CTE.SEQUENCIA > 1 THEN CTE.SEQUENCIA END) - 1, 0) AS ULT"
        + cols + "\n"
        + "    FROM TGFCTE CTE\n"
        + "   WHERE CTE.CODEMP = " + int(inv.CODEMP) + "\n"
        + "     AND CTE.DTCONTAGEM = TO_DATE('" + dtKey(inv.DTKEY) + "', 'YYYYMMDDHH24MISS')\n"
        + "   GROUP BY CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE, CTE.TIPO, CTE.CODPARC, CTE.CODVOL\n"
        + "  ) X\n"
        + " INNER JOIN TGFPRO PRO ON PRO.CODPROD = X.CODPROD\n"
        + "  LEFT JOIN TGFGRU GRU ON GRU.CODGRUPOPROD = PRO.CODGRUPOPROD\n"
        + "  LEFT JOIN TGFLOC LOC ON LOC.CODLOCAL = X.CODLOCAL\n"
        + "  LEFT JOIN TGFPAR PAR ON PAR.CODPARC = X.CODPARC\n"
        + " ORDER BY PRO.DESCRPROD, X.CODLOCAL, X.CONTROLE\n"
        + ") WHERE ROWNUM <= " + (CFG.MAX_LINHAS + 1);
    }
  };

  /* =========================================================================
     UTILITARIOS
     ========================================================================= */
  var $ = function(id){ return document.getElementById(id); };
  var DEMO = typeof window.executeQuery !== 'function';

  function int(v){ var n = parseInt(v, 10); if(isNaN(n)) throw new Error('Valor numérico inválido: ' + v); return n; }
  function dtKey(v){ if(!/^\d{14}$/.test(String(v))) throw new Error('Data inválida: ' + v); return String(v); }
  function vazio(v){ return v === null || v === undefined || v === ''; }
  function num(v){ var n = typeof v === 'number' ? v : parseFloat(String(vazio(v) ? '' : v).replace(',', '.')); return isNaN(n) ? 0 : n; }
  function esc(v){ if(vazio(v)) return ''; return String(v).replace(/[&<>"']/g, function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]; }); }
  var ACENTOS = new RegExp('[' + String.fromCharCode(0x300) + '-' + String.fromCharCode(0x36f) + ']', 'g');
  function norm(s){ return String(s || '').normalize('NFD').replace(ACENTOS, '').toLowerCase(); }
  var fmtQ = new Intl.NumberFormat('pt-BR', {maximumFractionDigits:4});
  var fmtI = new Intl.NumberFormat('pt-BR');
  var fmtP = new Intl.NumberFormat('pt-BR', {minimumFractionDigits:1, maximumFractionDigits:1});
  function q(v){ return vazio(v) ? '<span class="nil">&mdash;</span>' : fmtQ.format(num(v)); }
  function r6(v){ return Math.round(v * 1e6) / 1e6; }

  var toastT;
  function toast(msg, err){
    var t = $('toast'); t.textContent = msg; t.className = 'toast show' + (err ? ' err' : '');
    clearTimeout(toastT); toastT = setTimeout(function(){ t.className = 'toast'; }, err ? 7000 : 3000);
  }
  function busy(on){ $('load').classList.toggle('on', !!on); }

  /* NORMALIZA O RETORNO DO executeQuery / DbExplorerSP PARA [{COLUNA: valor}] (MESMA LEITURA DO PAINEL NFxCTe) */
  var CHAVES_LINHAS = ['rows', 'row', 'data', 'records', 'result', 'resultSet', 'resultset', 'entities', 'entity'];
  var CHAVES_META = ['fieldsMetadata', 'fieldsMetaData', 'fieldMetadata', 'metadata', 'metaData', 'columns', 'fields', 'campos'];
  function unwrap(v){ return (v && typeof v === 'object' && !Array.isArray(v) && Object.prototype.hasOwnProperty.call(v, '$')) ? v.$ : v; }
  function nomeColuna(m, i){
    m = unwrap(m);
    if(typeof m === 'string') return m;
    if(m && typeof m === 'object') return unwrap(m.name || m.fieldName || m.nome || m.label || m.description || m.columnName) || ('C' + i);
    return 'C' + i;
  }
  function acha(d, chaves, prof){
    if(!d || typeof d !== 'object' || prof > 5) return undefined;
    for(var i = 0; i < chaves.length; i++){ if(Object.prototype.hasOwnProperty.call(d, chaves[i]) && Array.isArray(d[chaves[i]])) return d[chaves[i]]; }
    var ks = Object.keys(d);
    for(var j = 0; j < ks.length; j++){ var r = acha(d[ks[j]], chaves, (prof || 0) + 1); if(r !== undefined) return r; }
    return undefined;
  }
  function primeiroArray(d, prof){
    if(Array.isArray(d)) return d;
    if(!d || typeof d !== 'object' || prof > 5) return null;
    var ks = Object.keys(d);
    for(var j = 0; j < ks.length; j++){ var r = primeiroArray(d[ks[j]], (prof || 0) + 1); if(r) return r; }
    return null;
  }
  function xmlParaLinhas(txt){
    var doc = new DOMParser().parseFromString(txt, 'text/xml');
    var metas = [].slice.call(doc.getElementsByTagName('fieldMetadata')).concat([].slice.call(doc.getElementsByTagName('field')));
    var nomes = metas.map(function(m, i){ return m.getAttribute('name') || m.getAttribute('nome') || m.textContent || ('C' + i); });
    return [].slice.call(doc.getElementsByTagName('row')).map(function(row){
      var o = {};
      [].slice.call(row.children).forEach(function(c, i){
        var k = /^f\d+$/i.test(c.tagName) && nomes.length ? nomes[parseInt(c.tagName.substring(1), 10)] : (nomes[i] && /^(f|c|v)$/i.test(c.tagName) ? nomes[i] : c.tagName);
        o[String(k).toUpperCase()] = c.textContent;
      });
      return o;
    });
  }
  function normalize(raw){
    var nada = []; nada.reconhecido = false;
    if(raw === null || raw === undefined || raw === '') return nada;
    var d = raw;
    if(d && d.nodeType) d = new XMLSerializer().serializeToString(d);
    if(typeof d === 'string'){
      var t = d.trim();
      if(t.charAt(0) === '<'){ var x = xmlParaLinhas(t); x.reconhecido = x.length > 0 || /<rows|<fieldsMetadata|<fieldMetadata/i.test(t); return x; }
      d = JSON.parse(t);
      if(typeof d === 'string') d = JSON.parse(d);
    }
    var linhas = Array.isArray(d) ? d : acha(d, CHAVES_LINHAS, 0);
    var meta = Array.isArray(d) ? null : acha(d, CHAVES_META, 0);
    var reconhecido = !!linhas;
    if(!linhas){ linhas = primeiroArray(d, 0) || []; if(linhas === meta) linhas = []; reconhecido = linhas.length > 0; }
    var nomes = meta ? meta.map(nomeColuna) : null;
    var out = linhas.map(function(r){
      var o = {};
      if(Array.isArray(r)) r.forEach(function(v, i){ o[String(nomes && nomes[i] ? nomes[i] : 'C' + i).toUpperCase()] = unwrap(v); });
      else if(r && typeof r === 'object') Object.keys(r).forEach(function(k){ o[k.toUpperCase()] = unwrap(r[k]); });
      return o;
    });
    out.reconhecido = reconhecido;
    return out;
  }

  function mgeSession(){
    var re = /[?&]mgeSession=([^&#]+)/, m = re.exec(location.search);
    try{ if(!m) m = re.exec(window.parent.location.search); }catch(e){}
    try{ if(!m) m = re.exec(window.top.location.search); }catch(e){}
    return m ? m[1] : '';
  }
  function decodeMsg(s){
    if(!s) return '';
    s = String(s);
    if(/^[A-Za-z0-9+\/=\s]+$/.test(s) && s.length % 4 === 0){ try{ return decodeURIComponent(escape(atob(s.replace(/\s/g, '')))); }catch(e){} }
    return s;
  }
  function viaDbExplorer(sql){
    var sess = mgeSession();
    var url = '/mge/service.sbr?serviceName=DbExplorerSP.executeQuery&outputType=json' + (sess ? '&mgeSession=' + sess : '');
    return fetch(url, {
      method: 'POST', credentials: 'include',
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: JSON.stringify({serviceName: 'DbExplorerSP.executeQuery', requestBody: {sql: sql}})
    }).then(function(r){ return r.text(); }).then(function(txt){
      var j;
      try{ j = JSON.parse(txt); }catch(e){ throw new Error('DbExplorer: resposta não é JSON (' + txt.substring(0, 200) + ')'); }
      if(String(j.status) !== '1') throw new Error('DbExplorer: ' + (decodeMsg(j.statusMessage) || 'status ' + j.status));
      return j;
    });
  }

  //DIAGNOSTICO: ULTIMO RETORNO DE CADA CONSULTA (TAMBEM EM window.INVDIV_RETORNOS NO CONSOLE)
  var RET = window.INVDIV_RETORNOS = {};
  function runQuery(nome, sql, ctx){
    return new Promise(function(resolve, reject){
      if(DEMO){ setTimeout(function(){ resolve(Mock.query(nome, ctx || {})); }, 250); return; }
      var info = RET[nome] = {sql: sql, fonte: null, bruto: null, erro: null};
      var fallback = function(motivo){
        viaDbExplorer(sql).then(function(j){ info.fonte = 'DbExplorerSP'; info.bruto = j; resolve(normalize(j)); })
          .catch(function(e){ info.erro = e.message; reject(new Error('Consulta ' + nome + ': ' + motivo + ' | ' + e.message)); });
      };
      if(CFG.FONTE === 'dbexplorer'){ fallback('executeQuery não utilizado'); return; }
      try{
        window.executeQuery(sql, [], function(value){
          var rows;
          try{ rows = normalize(value); }catch(e){ rows = []; rows.reconhecido = false; }
          if(rows.reconhecido || CFG.FONTE === 'executeQuery'){ info.fonte = 'executeQuery'; info.bruto = value; resolve(rows); return; }
          fallback('retorno do executeQuery não reconhecido');
        }, function(err){
          var msg = err && err.message ? err.message : (typeof err === 'object' ? JSON.stringify(err) : err);
          info.erro = msg;
          if(CFG.FONTE === 'executeQuery') reject(new Error('Consulta ' + nome + ': ' + msg));
          else fallback('executeQuery: ' + msg);
        });
      }catch(e){ fallback('executeQuery: ' + e.message); }
    });
  }

  /* =========================================================================
     ESTADO E REGRAS DE COMPARACAO
     ========================================================================= */
  var state = {
    ano: '', invs: [], inv: null, nCont: 0, rows: [],
    base: 'cp', alvo: 'ult',          //'cp' = COPIA | 'ult' = ULTIMA CONTAGEM | 'c1'..'cN' = CONTAGEM N
    st: 'div', q: '', loc: '',
    sort: {k: 'prod', dir: 1}
  };

  var STATUS = {
    ok:   {nome:'Confere',       c:'var(--primary)'},
    sob:  {nome:'Sobra',         c:'var(--warn)'},
    fal:  {nome:'Falta',         c:'var(--err)'},
    nao:  {nome:'Não contado',   c:'var(--text)'},
    fora: {nome:'Fora da base',  c:'var(--text)'},
    na:   {nome:'Sem dados',     c:'var(--muted-2)'}
  };
  var DIVERGENTES = {sob:1, fal:1, nao:1, fora:1};

  function nomeCol(k){ return k === 'cp' ? 'Cópia' : k === 'ult' ? 'Última contagem' : 'Contagem ' + k.substring(1); }
  function valor(r, k){
    if(k === 'cp') return vazio(r.QCOPIA) ? null : num(r.QCOPIA);
    if(k === 'ult'){ var u = num(r.ULT); return u > 0 && !vazio(r['C' + u]) ? num(r['C' + u]) : null; }
    var v = r['C' + k.substring(1)];
    return vazio(v) ? null : num(v);
  }

  //CALCULA STATUS E DIFERENCA (ALVO - BASE) DE CADA ITEM
  function calcular(){
    state.rows.forEach(function(r){
      var b = valor(r, state.base), a = valor(r, state.alvo);
      r._b = b; r._a = a; r._d = null;
      if(a === null && b === null) r._st = 'na';
      else if(a === null) r._st = b === 0 ? 'ok' : 'nao';
      else if(b === null){ r._st = a === 0 ? 'ok' : 'fora'; r._d = a; }
      else{ r._d = r6(a - b); r._st = r._d > 0 ? 'sob' : r._d < 0 ? 'fal' : 'ok'; }
      //CONTAGENS DIVERGENTES ENTRE SI (2 OU MAIS CONTAGENS COM QUANTIDADES DIFERENTES)
      var vs = [];
      for(var k = 1; k <= state.nCont; k++){ if(!vazio(r['C' + k])) vs.push(r6(num(r['C' + k]))); }
      r._recont = vs.length > 1 && vs.some(function(v){ return v !== vs[0]; });
    });
  }

  /* =========================================================================
     CARGA
     ========================================================================= */
  //LISTA OS ANOS COM COPIA; MANTEM O ANO ESCOLHIDO SE AINDA EXISTIR, SENAO USA O MAIS RECENTE
  function carregarAnos(){
    busy(true);
    return runQuery('anos', SQL.anos()).then(function(rows){
      var sel = $('ano');
      if(!rows.length){
        sel.innerHTML = '<option value="">&mdash;</option>';
        $('inv').innerHTML = '<option value="">Nenhuma cópia de estoque encontrada</option>';
        state.ano = ''; state.inv = null; state.rows = []; render(); busy(false); return;
      }
      var anos = rows.map(function(r){ return String(int(r.ANO)); });
      if(anos.indexOf(state.ano) < 0) state.ano = anos[0];
      sel.innerHTML = rows.map(function(r, i){
        var n = num(r.QTDINV);
        return '<option value="' + anos[i] + '"' + (anos[i] === state.ano ? ' selected' : '') + '>' + anos[i] + (n ? ' (' + n + ')' : '') + '</option>';
      }).join('');
      return carregarInventarios();
    }).catch(function(e){ busy(false); toast(e.message, true); mostrarErro(e.message); });
  }

  function carregarInventarios(){
    busy(true);
    return runQuery('inventarios', SQL.inventarios(state.ano), {ano: state.ano}).then(function(rows){
      state.invs = rows;
      var sel = $('inv');
      if(!rows.length){
        sel.innerHTML = '<option value="">Nenhuma cópia de estoque em ' + esc(state.ano) + '</option>';
        state.inv = null; state.rows = []; render(); busy(false); return;
      }
      var atual = state.inv ? state.inv.CODEMP + '|' + state.inv.DTKEY : '';
      sel.innerHTML = rows.map(function(r, i){
        var nc = num(r.QTDCONT);
        return '<option value="' + i + '">' + esc(r.DTCONTAGEM) + ' · Emp ' + esc(r.CODEMP) + (r.NOMEFANTASIA ? ' ' + esc(r.NOMEFANTASIA) : '')
          + ' · ' + (nc ? nc + ' contage' + (nc > 1 ? 'ns' : 'm') : 'sem contagem') + '</option>';
      }).join('');
      var idx = 0;
      rows.forEach(function(r, i){ if(r.CODEMP + '|' + r.DTKEY === atual) idx = i; });
      sel.value = String(idx);
      return carregarItens(rows[idx]);
    }).catch(function(e){ busy(false); toast(e.message, true); mostrarErro(e.message); });
  }

  function carregarItens(inv){
    state.inv = inv;
    state.nCont = Math.min(num(inv.QTDCONT), CFG.MAX_CONT);
    montarComparadores();
    busy(true);
    return runQuery('itens', SQL.itens(inv), {inv: inv}).then(function(rows){
      if(rows.length > CFG.MAX_LINHAS){ rows = rows.slice(0, CFG.MAX_LINHAS); toast('Mais de ' + fmtI.format(CFG.MAX_LINHAS) + ' itens: lista limitada.', true); }
      state.rows = rows;
      montarLocais();
      calcular();
      render();
    }).catch(function(e){ toast(e.message, true); mostrarErro(e.message); })
      .then(function(){ busy(false); });
  }

  function mostrarErro(msg){
    $('tbl').innerHTML = '<div class="empty"><b>Erro ao carregar</b>' + esc(msg) + '</div>';
  }

  function montarComparadores(){
    var n = state.nCont, ops = function(lista, sel){
      return lista.map(function(k){ return '<option value="' + k + '"' + (k === sel ? ' selected' : '') + '>' + nomeCol(k) + '</option>'; }).join('');
    };
    var cs = []; for(var k = 1; k <= n; k++) cs.push('c' + k);
    //MANTEM A ESCOLHA SE A CONTAGEM AINDA EXISTIR NESTE INVENTARIO
    if(state.base !== 'cp' && cs.indexOf(state.base) < 0) state.base = 'cp';
    if(state.alvo !== 'ult' && cs.indexOf(state.alvo) < 0) state.alvo = 'ult';
    $('base').innerHTML = ops(['cp'].concat(cs), state.base);
    $('alvo').innerHTML = ops(['ult'].concat(cs), state.alvo);
  }

  function montarLocais(){
    var vistos = {}, lista = [];
    state.rows.forEach(function(r){ if(!vistos[r.CODLOCAL]){ vistos[r.CODLOCAL] = 1; lista.push(r); } });
    lista.sort(function(a, b){ return num(a.CODLOCAL) - num(b.CODLOCAL); });
    if(state.loc && !vistos[state.loc]) state.loc = '';
    $('loc').innerHTML = '<option value="">Todos os locais</option>' + lista.map(function(r){
      return '<option value="' + esc(r.CODLOCAL) + '"' + (String(r.CODLOCAL) === state.loc ? ' selected' : '') + '>' + esc(r.CODLOCAL) + ' - ' + esc(r.DESCRLOCAL || '') + '</option>';
    }).join('');
  }

  /* =========================================================================
     RENDER
     ========================================================================= */
  function doLocal(r){ return !state.loc || String(r.CODLOCAL) === state.loc; }
  function textoBusca(r){
    if(r._txt === undefined) r._txt = norm([r.CODPROD, r.DESCRPROD, r.REFERENCIA, r.CONTROLE, r.CODVOL, r.DESCRGRUPOPROD, r.CODLOCAL, r.DESCRLOCAL, r.NOMEPARC].join(' '));
    return r._txt;
  }
  function filtrados(){
    return state.rows.filter(function(r){
      if(!doLocal(r)) return false;
      if(state.st === 'div' && !DIVERGENTES[r._st]) return false;
      if(state.st === 'rec' && !r._recont) return false;
      if(state.st !== 'div' && state.st !== 'rec' && state.st !== 'all' && r._st !== state.st) return false;
      if(state.q && textoBusca(r).indexOf(state.q) < 0) return false;
      return true;
    });
  }

  function renderKpis(){
    var c = {all:0, div:0, ok:0, sob:0, fal:0, nao:0, fora:0, rec:0, na:0};
    state.rows.forEach(function(r){
      if(!doLocal(r)) return;
      c.all++; c[r._st]++;
      if(DIVERGENTES[r._st]) c.div++;
      if(r._recont) c.rec++;
    });
    var aval = c.all - c.na;
    var acur = aval ? c.ok / aval * 100 : 0;
    var foraNome = state.base === 'cp' ? 'Fora da cópia' : 'Fora da ' + nomeCol(state.base).toLowerCase();
    var cards = [
      {k:'div',  l:'Divergências',  v:c.div,  s:'Acuracidade ' + fmtP.format(acur) + '%', c:'var(--err)'},
      {k:'ok',   l:'Conferem',      v:c.ok,   s:'alvo = base',                         c:'var(--primary)'},
      {k:'sob',  l:'Sobras',        v:c.sob,  s:'contado acima da base',               c:'var(--warn)'},
      {k:'fal',  l:'Faltas',        v:c.fal,  s:'contado abaixo da base',              c:'var(--err)'},
      {k:'nao',  l:'Não contados',  v:c.nao,  s:'sem ' + nomeCol(state.alvo).toLowerCase(), c:'var(--muted-2)'},
      {k:'fora', l:foraNome,        v:c.fora, s:'contado, sem base',                   c:'var(--muted-2)'},
      {k:'rec',  l:'Recontagem difere', v:c.rec, s:'contagens diferentes entre si',    c:'var(--muted-2)'},
      {k:'all',  l:'Todos os itens', v:c.all, s:fmtI.format(state.nCont) + ' contage' + (state.nCont === 1 ? 'm' : 'ns'), c:'var(--muted-2)'}
    ];
    $('kpis').innerHTML = cards.map(function(k){
      return '<button class="kpi" type="button" data-k="' + k.k + '" aria-pressed="' + (state.st === k.k) + '" style="--c:' + k.c + '">'
        + '<span class="l">' + esc(k.l) + '</span><span class="v">' + fmtI.format(k.v) + '</span><span class="s">' + esc(k.s) + '</span></button>';
    }).join('');
    $('sub').textContent = state.inv
      ? 'Inventário de ' + state.inv.DTCONTAGEM + ' · Empresa ' + state.inv.CODEMP + ' · ' + nomeCol(state.base) + ' x ' + nomeCol(state.alvo)
      : 'Cópia de estoque x contagens';
  }

  //COLUNAS DA TABELA (CHAVE DE ORDENACAO + CABECALHO)
  function colunas(){
    var cs = [{k:'prod', t:'Produto', fix:1}, {k:'ctl', t:'Controle / Lote'}, {k:'loc', t:'Local'}, {k:'cp', t:'Cópia', n:1, sep:1}];
    for(var i = 1; i <= state.nCont; i++) cs.push({k:'c' + i, t:'Cont. ' + i, n:1});
    cs.push({k:'ult', t:'Última', n:1}, {k:'dif', t:'Diferença', n:1, sep:1}, {k:'st', t:'Situação'});
    return cs;
  }
  function controle(r){ return String(vazio(r.CONTROLE) ? '' : r.CONTROLE).trim(); }
  function chaveOrd(r, k){
    if(k === 'prod') return norm(r.DESCRPROD) + '|' + r.CODPROD;
    if(k === 'ctl') return norm(controle(r)) || '~~~~'; //SEM CONTROLE VAI PARA O FIM (SO ASCII: CARACTERES ESPECIAIS QUEBRAM O COMPILADOR DE JSP)
    if(k === 'loc') return num(r.CODLOCAL);
    if(k === 'dif') return r._d === null ? -Infinity : Math.abs(r._d);
    if(k === 'st') return r._st;
    var v = valor(r, k); return v === null ? -Infinity : v;
  }
  function ordenar(lista){
    var k = state.sort.k, dir = state.sort.dir;
    return lista.slice().sort(function(a, b){
      var x = chaveOrd(a, k), y = chaveOrd(b, k);
      return (x < y ? -1 : x > y ? 1 : 0) * dir;
    });
  }

  function celQtd(r, k){
    var v = valor(r, k), cls = 'n' + (k === 'cp' ? ' sep' : '');
    if(k === state.base) cls += ' base';
    if(k === state.alvo) cls += ' alvo';
    var difere = k !== 'cp' && v !== null && r._b !== null && k !== state.base && r6(v - r._b) !== 0;
    return '<td class="' + cls + '"><span class="q' + (difere ? ' dif' : '') + '">' + q(v) + '</span></td>';
  }

  function linhaHtml(r){
    var st = STATUS[r._st];
    var ctl = controle(r);
    var extra = [];
    if(r.CODVOL) extra.push(esc(r.CODVOL));
    if(r.TIPO && r.TIPO !== 'P') extra.push('Tipo ' + esc(r.TIPO) + (num(r.CODPARC) ? ' · Parc ' + esc(r.CODPARC) + ' ' + esc(r.NOMEPARC || '') : ''));
    if(r.DESCRGRUPOPROD) extra.push(esc(r.DESCRGRUPOPROD));
    var h = '<tr style="--c:' + st.c + '">'
      + '<td class="fix"><div class="prod" title="' + esc(r.CODPROD + ' - ' + r.DESCRPROD) + '"><b><span class="cd">' + esc(r.CODPROD) + '</span>' + esc(r.DESCRPROD) + '</b><small>' + extra.join(' · ') + '</small></div></td>'
      + '<td>' + (ctl ? '<span class="chip">' + esc(ctl) + '</span>' : '<span class="nil">&mdash;</span>') + '</td>'
      + '<td><div class="loc" title="' + esc(r.CODLOCAL + ' - ' + (r.DESCRLOCAL || '')) + '"><span>' + esc(r.CODLOCAL) + '</span><small>' + esc(r.DESCRLOCAL || '') + '</small></div></td>'
      + celQtd(r, 'cp');
    for(var i = 1; i <= state.nCont; i++) h += celQtd(r, 'c' + i);
    h += celQtd(r, 'ult');
    var d = r._d;
    h += '<td class="n sep">' + (d === null || d === 0 ? '<span class="nil">' + (d === 0 ? '0' : '&mdash;') + '</span>'
      : '<span class="dp ' + (d > 0 ? 'pos' : 'neg') + '">' + (d > 0 ? '+' : '') + fmtQ.format(d) + '</span>') + '</td>';
    h += '<td><span class="st">' + (r._st === 'fora' && state.base === 'cp' ? 'Fora da cópia' : st.nome) + '</span>'
      + (r._recont ? '<span class="rec" title="As contagens deste item têm quantidades diferentes entre si">&#8635; recontagem</span>' : '') + '</td></tr>';
    return h;
  }

  function renderTabela(){
    if(!state.inv){ $('tbl').innerHTML = '<div class="empty"><b>Nenhum inventário</b>Gere a cópia de estoque na tela "Cópia de Estoque".</div>'; $('info').textContent = ''; return; }
    var lista = ordenar(filtrados());
    $('info').textContent = fmtI.format(lista.length) + ' de ' + fmtI.format(state.rows.length) + ' itens';
    if(!lista.length){
      $('tbl').innerHTML = '<div class="empty"><b>Nenhum item neste filtro</b>' + (state.st === 'div' ? 'Sem divergências entre ' + esc(nomeCol(state.base)) + ' e ' + esc(nomeCol(state.alvo)) + '.' : 'Tente outro filtro ou busca.') + '</div>';
      return;
    }
    var cs = colunas();
    var head = '<tr>' + cs.map(function(c){
      var ehBase = c.k === state.base, ehAlvo = c.k === state.alvo;
      var cls = (c.n ? 'n' : '') + (c.fix ? ' fix' : '') + (c.sep ? ' sep' : '') + (ehBase ? ' base' : '') + (ehAlvo ? ' alvo' : '');
      var ar = state.sort.k === c.k ? '<span class="ar">' + (state.sort.dir > 0 ? '&#9650;' : '&#9660;') + '</span>' : '';
      var hb = ehBase ? '<span class="hb">base</span>' : ehAlvo ? '<span class="hb">alvo</span>' : '';
      return '<th class="' + cls + '" data-s="' + c.k + '">' + c.t + hb + ar + '</th>';
    }).join('') + '</tr>';
    var corpo = lista.slice(0, CFG.MAX_TELA).map(linhaHtml).join('');
    $('tbl').innerHTML = '<table><thead>' + head + '</thead><tbody>' + corpo + '</tbody></table>'
      + (lista.length > CFG.MAX_TELA ? '<div class="more">Exibindo ' + fmtI.format(CFG.MAX_TELA) + ' de ' + fmtI.format(lista.length) + ' itens. Refine a busca ou use "Exportar" para ver todos.</div>' : '');
  }

  function render(){ renderKpis(); renderTabela(); }

  /* =========================================================================
     EXPORTAR (CSV ; PARA EXCEL)
     ========================================================================= */
  function exportar(){
    var lista = ordenar(filtrados());
    if(!lista.length){ toast('Nada para exportar.'); return; }
    var dec = function(v){ return v === null ? '' : String(r6(v)).replace('.', ','); };
    var cel = function(v){ v = vazio(v) ? '' : String(v); return /[;"\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
    var cab = ['CODPROD', 'PRODUTO', 'CONTROLE', 'VOLUME', 'GRUPO', 'CODLOCAL', 'LOCAL', 'TIPO', 'CODPARC', 'COPIA'];
    for(var i = 1; i <= state.nCont; i++) cab.push('CONTAGEM ' + i);
    cab.push('ULTIMA', 'BASE (' + nomeCol(state.base) + ')', 'ALVO (' + nomeCol(state.alvo) + ')', 'DIFERENCA', 'SITUACAO', 'RECONTAGEM DIFERE');
    var linhas = [cab.join(';')];
    lista.forEach(function(r){
      var l = [r.CODPROD, r.DESCRPROD, String(r.CONTROLE || '').trim(), r.CODVOL, r.DESCRGRUPOPROD, r.CODLOCAL, r.DESCRLOCAL, r.TIPO, r.CODPARC].map(cel);
      l.push(dec(valor(r, 'cp')));
      for(var k = 1; k <= state.nCont; k++) l.push(dec(valor(r, 'c' + k)));
      l.push(dec(valor(r, 'ult')), dec(r._b), dec(r._a), dec(r._d), STATUS[r._st].nome, r._recont ? 'SIM' : '');
      linhas.push(l.join(';'));
    });
    var blob = new Blob([String.fromCharCode(0xFEFF) + linhas.join('\r\n')], {type: 'text/csv;charset=utf-8'});
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'divergencias_inventario_emp' + state.inv.CODEMP + '_' + String(state.inv.DTKEY).substring(0, 8) + '.csv';
    document.body.appendChild(a); a.click();
    setTimeout(function(){ URL.revokeObjectURL(a.href); a.remove(); }, 1000);
    toast(fmtI.format(lista.length) + ' itens exportados.');
  }

  /* =========================================================================
     EVENTOS
     ========================================================================= */
  $('inv').addEventListener('change', function(){ var r = state.invs[int(this.value)]; if(r) carregarItens(r); });
  $('base').addEventListener('change', function(){ state.base = this.value; calcular(); render(); });
  $('alvo').addEventListener('change', function(){ state.alvo = this.value; calcular(); render(); });
  $('ano').addEventListener('change', function(){ state.ano = this.value; carregarInventarios(); });
  $('btnAtu').addEventListener('click', carregarAnos);
  $('btnExp').addEventListener('click', exportar);
  $('loc').addEventListener('change', function(){ state.loc = this.value; render(); });
  var tBusca;
  $('q').addEventListener('input', function(){
    var v = this.value;
    clearTimeout(tBusca); tBusca = setTimeout(function(){ state.q = norm(v.trim()); renderTabela(); }, 150);
  });
  $('kpis').addEventListener('click', function(e){
    var b = e.target.closest('.kpi'); if(!b) return;
    state.st = b.getAttribute('data-k'); render();
  });
  $('tbl').addEventListener('click', function(e){
    var th = e.target.closest('th[data-s]'); if(!th) return;
    var k = th.getAttribute('data-s');
    state.sort = state.sort.k === k ? {k:k, dir:-state.sort.dir} : {k:k, dir:(k === 'prod' || k === 'ctl' || k === 'loc' || k === 'st') ? 1 : -1};
    renderTabela();
  });
  $('lnkDiag').addEventListener('click', function(){
    var txt = '';
    Object.keys(RET).forEach(function(n){
      var i = RET[n], bruto = '';
      try{ bruto = JSON.stringify(i.bruto, null, 1); }catch(e){ bruto = String(i.bruto); }
      txt += '===== ' + n + ' =====\nfonte: ' + (i.fonte || '-') + '\nerro: ' + (i.erro || '-') + '\nSQL:\n' + i.sql + '\nretorno:\n' + String(bruto).substring(0, 4000) + '\n\n';
    });
    $('diagTxt').value = txt || (DEMO ? 'Modo demonstração (fora do Sankhya): nenhuma consulta executada.' : 'Nenhuma consulta executada ainda.');
    $('ov').classList.add('open');
  });
  $('diagFechar').addEventListener('click', function(){ $('ov').classList.remove('open'); });

  /* ESCONDE A MOLDURA NATIVA DO GADGET (MESMA SOLUCAO DO PAINEL CONTABIL) */
  function esconderMolduraSankhya(){
    try{
      var fe = window.frameElement;
      if(!fe || window.parent === window.top) return;
      var pd = fe.ownerDocument;
      fe.setAttribute('data-agrisan-full', '1');
      if(!pd.getElementById('agrisan-full-css')){
        var st = pd.createElement('style');
        st.id = 'agrisan-full-css';
        st.textContent = 'iframe[data-agrisan-full]{position:fixed!important;left:0!important;top:0!important;right:auto!important;bottom:auto!important;'
          + 'width:100%!important;height:100%!important;max-width:none!important;max-height:none!important;margin:0!important;padding:0!important;'
          + 'border:0!important;transform:none!important;z-index:2147483000!important;background:#f3f5f8!important;visibility:visible!important}'
          + 'html,body{overflow:hidden!important}';
        (pd.head || pd.documentElement).appendChild(st);
      }
    }catch(e){}
  }

  /* =========================================================================
     DADOS DE DEMONSTRACAO (SO FORA DO SANKHYA - SEM executeQuery)
     ========================================================================= */
  var Mock = {
    invs: [
      {CODEMP:'1', NOMEFANTASIA:'AGRISAN MATRIZ', DTKEY:'20261115000000', DTCONTAGEM:'15/11/2026', ITENSCOPIA:'180', QTDCONT:'3'},
      {CODEMP:'2', NOMEFANTASIA:'AGRISAN FILIAL', DTKEY:'20260630000000', DTCONTAGEM:'30/06/2026', ITENSCOPIA:'120', QTDCONT:'1'},
      {CODEMP:'1', NOMEFANTASIA:'AGRISAN MATRIZ', DTKEY:'20251231000000', DTCONTAGEM:'31/12/2025', ITENSCOPIA:'180', QTDCONT:'2'},
      {CODEMP:'1', NOMEFANTASIA:'AGRISAN MATRIZ', DTKEY:'20141231000000', DTCONTAGEM:'31/12/2014', ITENSCOPIA:'120', QTDCONT:'1'}
    ],
    query: function(nome, ctx){
      var a;
      if(nome === 'anos'){
        var cont = {};
        Mock.invs.forEach(function(r){ var y = r.DTKEY.substring(0, 4); cont[y] = (cont[y] || 0) + 1; });
        a = Object.keys(cont).sort().reverse().map(function(y){ return {ANO:y, QTDINV:String(cont[y])}; });
        a.reconhecido = true; return a;
      }
      if(nome === 'inventarios'){ a = Mock.invs.filter(function(r){ return r.DTKEY.substring(0, 4) === String(ctx.ano); }); a.reconhecido = true; return a; }
      var inv = ctx.inv, n = num(inv.QTDCONT), seed = num(inv.CODEMP) * 97;
      var rnd = function(){ seed = (seed * 9301 + 49297) % 233280; return seed / 233280; };
      var prods = ['ADUBO NPK 04-14-08 50KG', 'UREIA AGRICOLA 50KG', 'GLIFOSATO 480 SL 20L', 'SEMENTE MILHO HIBRIDO 60M', 'CALCARIO DOLOMITICO TON',
        'FUNGICIDA AZOXISTROBINA 5L', 'INSETICIDA LAMBDA 1L', 'OLEO MINERAL 5L', 'SEMENTE SOJA 40KG', 'SULFATO DE AMONIO 50KG', 'ESPALHANTE ADESIVO 1L', 'HERBICIDA 2,4-D 20L'];
      var locs = [['101', 'DEPOSITO CENTRAL'], ['102', 'ARMAZEM 2'], ['201', 'LOJA']];
      var rows = [];
      for(var i = 0; i < (inv.CODEMP === '1' ? 180 : 120); i++){
        var loc = locs[i % 3], cp = Math.round(rnd() * 400), r = {
          CODLOCAL:loc[0], DESCRLOCAL:loc[1], CODPROD:String(1000 + i), DESCRPROD:prods[i % prods.length] + (i >= prods.length ? ' L' + Math.floor(i / prods.length) : ''),
          CONTROLE: i % 5 === 0 ? 'LT' + (2600 + i) : ' ', TIPO:'P', CODPARC:'0', CODVOL: i % 4 === 0 ? 'L' : 'UN', DESCRGRUPOPROD: i % 2 ? 'DEFENSIVOS' : 'FERTILIZANTES',
          QCOPIA: String(cp), ULT: '0'
        };
        var x = rnd();
        if(x > 0.97) r.QCOPIA = null;      //FORA DA COPIA
        var c1 = x < 0.05 ? null : (x < 0.72 ? cp : cp + Math.round((rnd() - 0.5) * 40));
        if(r.QCOPIA === null) c1 = Math.round(rnd() * 30) + 1;
        if(c1 !== null){ r.C1 = String(c1); r.ULT = '1'; }
        for(var k = 2; k <= n; k++){
          if(c1 !== null && c1 !== cp && rnd() < 0.8){ var ck = rnd() < 0.6 ? cp : c1 + Math.round((rnd() - 0.5) * 6); r['C' + k] = String(ck); r.ULT = String(k); }
        }
        rows.push(r);
      }
      rows.reconhecido = true;
      return rows;
    }
  };

  esconderMolduraSankhya();
  if(DEMO) toast('Demonstração: aberto fora do Sankhya, usando dados fictícios.');
  carregarAnos();
})();
</script>
</body>
</html>
