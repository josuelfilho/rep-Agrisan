<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isELIgnored="false"%>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Gestão de Estoque e Inventários</title>
<snk:load/>
<!--
  DASHBOARD HTML5 - GESTAO DE ESTOQUE E INVENTARIOS (AGRISAN)
  COMPLEMENTA A TELA OPERACIONAL "DIVERGENCIAS DE INVENTARIO" (painelDivergenciaInventario), MESMA IDENTIDADE VISUAL.

  BLOCOS:
  1. KPIs: VALOR EM ESTOQUE (CUSTO MEDIO S/ ICMS), INVENTARIOS CONCLUIDOS NO PERIODO (x PERIODO ANTERIOR, MEDIA DE DIAS ENTRE ELES),
     SALDO LIQUIDO DE AJUSTES (R$ E QTD) E ACURACIDADE (ITENS CONTADOS SEM DIVERGENCIA / ITENS CONTADOS)
  2. GRAFICOS: AJUSTES MENSAIS (SOBRAS ACIMA DO ZERO, FALTAS ABAIXO; R$ / ITENS / UNIDADES) E INVENTARIOS POR MES (CONCLUIDOS x PENDENTES)
  3. CURVA ABC (POR PRODUTO, PELO VALOR) + POSICAO ATUAL ORDENADA POR QUANTIDADE (ROLAGEM VIRTUAL, EXPORTA CSV)

  REGRAS:
  - POSICAO: TGFEST (TIPO = 'P', SALDO > 0) x CUSTO MAIS RECENTE DA TGFCUS ATE HOJE POR CODEMP + CODPROD.
  - CURVA ABC: CALCULADA POR PRODUTO (SKU) ORDENANDO PELO VALOR TOTAL DESC (WINDOW FUNCTIONS); A <= 60%, B <= 80%, C > 80%.
    O 1o PRODUTO E SEMPRE "A" (MESMO QUE SOZINHO PASSE DE 60%). A EXIBICAO E ORDENADA POR QUANTIDADE DESC.
  - INVENTARIO = CODEMP + DTCONTAGEM NA TGFCTE (MESMA CHAVE DA TELA OPERACIONAL; COPIA = SEQUENCIA 1, CONTAGEM N = SEQUENCIA N+1).
    CONCLUIDO = AD_CONTFINAL = 'S' (SE O CAMPO EXISTIR); SEM O CAMPO, CONCLUIDO = TEM AO MENOS UMA CONTAGEM.
    SE EXISTIR DTCOPIA, A DURACAO = DTCONTAGEM - DTCOPIA (DIAS).
  - AJUSTES: TGFCAB/TGFITE DAS TOPs DA PREFERENCIA AD_HBTOPSGERINV (TSIPAR.TEXTO, LISTA SEPARADA POR VIRGULA), STATUSNOTA = 'L',
    ATUALESTOQUE 1 = SOBRA (PARA CIMA), -1 = FALTA (PARA BAIXO). VALOR = QTDNEG x CUSTO S/ ICMS VIGENTE NA DTNEG (SEM CUSTO: VLRUNIT).
  - AS COLUNAS DTCOPIA, AD_CONTFINAL E O CAMPO DE CUSTO (CUSSEMICM / CUSMEDSICM) SAO DETECTADOS NO DICIONARIO (ALL_TAB_COLUMNS).
  OBS: NAO USAR TEMPLATE LITERALS COM CIFRAO+CHAVE NO JS (O JSP INTERPRETA COMO EL).
  OBS: O SANKHYA ENTREGA A PAGINA EM LATIN-1: SIMBOLOS FORA DELE VIRAM "?". NO HTML USAR ENTIDADES; NO JS USAR ESCAPES \uXXXX.
  OBS: AS CONSULTAS NAO USAM "WITH" (O DbExplorer PODE RECUSAR SQL QUE NAO COMECA POR SELECT): CTEs VIRARAM SUBCONSULTAS.
-->
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
  :root{
    --bg:#f3f5f8; --card:#ffffff; --line:#e4e8ee; --line-soft:#eef1f5;
    --text:#1d2633; --muted:#6b7686; --muted-2:#97a1af;
    --primary:#0f7b6c; --primary-50:#e7f4f1;
    --warn:#b45309; --warn-50:#fdf3e2; --err:#c0262d; --err-50:#fdecec;
    /* CURVA ABC: UMA MATIZ (VERDE DA MARCA), DO ESCURO (A) AO CLARO (C) */
    --abc-a:#0f6b5e; --abc-b:#4f9e8f; --abc-c:#a9d3c9;
    --pend:#c3c9d2;
    --radius:12px;
    --shadow:0 1px 2px rgba(16,24,40,.05),0 1px 3px rgba(16,24,40,.07);
    --font:"Inter","Segoe UI Variable Text","Segoe UI",Roboto,"Helvetica Neue",Arial,sans-serif;
  }
  *{box-sizing:border-box}
  html,body{height:100%}
  body{margin:0;background:var(--bg);color:var(--text);font:12px/1.4 var(--font);-webkit-font-smoothing:antialiased;
    font-variant-numeric:tabular-nums;font-feature-settings:"tnum","cv11"}
  button,input,select{font:inherit;color:inherit}
  .app{min-height:100%;padding:8px 10px 10px;display:flex;flex-direction:column;gap:8px}

  /* CABECALHO + FILTROS GLOBAIS */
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
  .fld select,.fld input{height:30px;border:0;border-radius:8px;padding:0 8px;background:#fff;color:var(--text);font-size:12.5px;max-width:220px}
  .fld input[type=month]{width:158px}
  .fld select:focus,.fld input:focus{outline:none;box-shadow:0 0 0 3px rgba(255,255,255,.45)}
  .hbtn{height:30px;border:1px solid rgba(255,255,255,.35);border-radius:8px;background:rgba(255,255,255,.12);color:#fff;padding:0 11px;cursor:pointer;
    display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12.5px}
  .hbtn:hover{background:rgba(255,255,255,.22)}
  .hbtn svg{width:15px;height:15px}

  /* LINHA 1: KPIs */
  .kpis{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:8px}
  .kpi{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:10px 14px 10px;min-width:0}
  .kpi .l{display:flex;align-items:center;gap:6px;font-size:11px;font-weight:500;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .kpi .l:before{content:"";flex:none;width:7px;height:7px;border-radius:50%;background:var(--c)}
  .kpi .v{display:block;margin-top:4px;font-size:22px;font-weight:650;letter-spacing:-.02em;line-height:1.15;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .kpi .v small{font-size:13px;font-weight:600;color:var(--muted);margin-left:6px;letter-spacing:0}
  .kpi .s{display:block;margin-top:3px;font-size:11px;color:var(--muted);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .kpi .s + .s{margin-top:1px;color:var(--muted-2)}
  .dl{display:inline-flex;align-items:center;gap:3px;font-weight:600;color:var(--text)}
  .dl i{font-style:normal;font-size:9px}
  .dl.up i{color:var(--primary)} .dl.dn i{color:var(--err)}

  /* CARTOES / PAINEIS */
  .row2{display:grid;grid-template-columns:minmax(0,1.45fr) minmax(0,1fr);gap:8px}
  .card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:10px 12px;min-width:0}
  .chd{display:flex;flex-wrap:wrap;align-items:center;gap:6px 12px;margin-bottom:6px}
  .chd h2{margin:0;font-size:13px;font-weight:650}
  .chd .sub{color:var(--muted);font-size:11px}
  .chd .sp{flex:1}
  .lg{display:flex;gap:12px;font-size:11px;color:var(--muted)}
  .lg span{display:inline-flex;align-items:center;gap:5px}
  .lg span:before{content:"";width:9px;height:9px;border-radius:2px;background:var(--c)}
  .seg{display:inline-flex;background:#f1f3f6;border-radius:8px;padding:2px}
  .seg button{border:0;background:transparent;height:24px;padding:0 10px;border-radius:6px;cursor:pointer;font-size:11.5px;font-weight:600;color:var(--muted)}
  .seg button[aria-pressed=true]{background:#fff;color:var(--text);box-shadow:0 1px 2px rgba(16,24,40,.12)}
  .expl{margin:-2px 0 6px;color:var(--muted);font-size:11px;line-height:1.35}
  .expl b{color:var(--text);font-weight:600}
  .chart{position:relative;height:236px}
  #chInv{height:214px}
  .chart svg{display:block;width:100%;height:100%;overflow:visible}
  .chart .ax{font-size:10px;fill:var(--muted-2)}
  .chart .grid{stroke:#eef1f5;stroke-width:1}
  .chart .zero{stroke:#aab3bf;stroke-width:1}
  .chart .hit{fill:transparent;cursor:default}
  .chart .hit.on{fill:rgba(15,123,108,.06)}
  .chart .msg{position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;color:var(--muted);padding:0 20px}
  .chart .msg b{color:var(--text);font-size:13px;margin-bottom:3px}
  .chart .msg a{color:var(--primary);cursor:pointer;text-decoration:underline;margin-top:4px}
  .tip{position:absolute;pointer-events:none;z-index:6;background:#fff;border:1px solid var(--line);border-radius:9px;padding:8px 10px;min-width:170px;
    box-shadow:0 10px 24px -8px rgba(16,24,40,.28);font-size:11px;display:none}
  .tip.on{display:block}
  .tip h4{margin:0 0 5px;font-size:11.5px;font-weight:650}
  .tip .tr{display:flex;align-items:center;gap:6px;justify-content:space-between;line-height:1.6}
  .tip .tr span{display:inline-flex;align-items:center;gap:5px;color:var(--muted)}
  .tip .tr span[style]:before{content:"";width:8px;height:8px;border-radius:2px;background:var(--c)}
  .tip .tr b{font-weight:600}
  .tip .tt{border-top:1px solid var(--line-soft);margin-top:4px;padding-top:4px}
  .tip .nt{color:var(--muted-2);margin-top:3px}

  /* LINHA 3: ABC + TABELA */
  .panel{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);display:flex;flex-direction:column;min-height:0;overflow:hidden}
  .abc{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px;padding:10px 12px;border-bottom:1px solid var(--line-soft)}
  .abcr{display:flex;flex-direction:column;gap:5px;text-align:left;border:1px solid var(--line);background:#fff;border-radius:10px;padding:8px 10px;cursor:pointer;min-width:0}
  .abcr:hover{border-color:#cfd6df}
  .abcr[aria-pressed=true]{border-color:var(--primary);box-shadow:0 0 0 1px var(--primary) inset;background:var(--primary-50)}
  .abcr .t{display:flex;align-items:center;gap:8px;font-size:11px;color:var(--muted);white-space:nowrap;overflow:hidden}
  .abcr .t b{color:var(--text);font-size:14px;font-weight:650}
  .abcr .t .pc{margin-left:auto;color:var(--text);font-weight:650;font-size:13px}
  .abcr .tk{height:8px;background:#f1f3f6;border-radius:4px;overflow:hidden}
  .abcr .tk i{display:block;height:100%;border-radius:4px;background:var(--c)}
  .abcr .d{font-size:10.5px;color:var(--muted-2);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
  .bdg{display:inline-flex;align-items:center;justify-content:center;width:20px;height:18px;border-radius:5px;font-size:10.5px;font-weight:700;flex:none}
  .bdg.A{background:var(--abc-a);color:#fff} .bdg.B{background:var(--abc-b);color:#fff} .bdg.C{background:var(--abc-c);color:#0d3b33}

  .bar{display:flex;flex-wrap:wrap;align-items:center;gap:8px;padding:10px 12px;border-bottom:1px solid var(--line-soft)}
  .bar h2{margin:0 6px 0 0;font-size:13px;font-weight:650}
  .search{position:relative;flex:1 1 240px;max-width:340px}
  .search svg{position:absolute;left:10px;top:50%;width:14px;height:14px;transform:translateY(-50%);color:var(--muted-2);pointer-events:none}
  .search input{width:100%;height:32px;border:1px solid transparent;border-radius:9px;padding:0 10px 0 31px;background:#f3f5f8;font-size:12px}
  .search input::placeholder{color:var(--muted-2)}
  .search input:focus{outline:none;background:#fff;border-color:var(--primary);box-shadow:0 0 0 3px var(--primary-50)}
  .bar .info{margin-left:auto;color:var(--muted);font-size:11.5px;font-weight:500}
  .btn{height:32px;border:1px solid var(--line);background:#fff;border-radius:9px;padding:0 12px;cursor:pointer;display:inline-flex;align-items:center;gap:6px;font-weight:600;font-size:12px}
  .btn:hover{background:var(--primary-50);border-color:var(--primary);color:var(--primary)}
  .btn.pri{background:var(--primary);border-color:var(--primary);color:#fff}
  .btn.pri:hover{background:#0c6a5d;color:#fff}
  .btn svg{width:14px;height:14px}
  .fchip{display:inline-flex;align-items:center;gap:6px;height:26px;padding:0 6px 0 9px;border-radius:7px;background:var(--primary-50);color:var(--primary);font-weight:600;font-size:11px}
  .fchip button{border:0;background:transparent;color:inherit;cursor:pointer;font-size:13px;line-height:1;padding:0 2px}

  /* TABELA COM ROLAGEM VIRTUAL: LINHAS DE ALTURA FIXA */
  .wrap{overflow:auto;height:min(560px,70vh);min-height:260px;position:relative}
  table{border-collapse:separate;border-spacing:0;width:100%;min-width:1400px;font-size:11px;table-layout:fixed}
  thead th.wr{white-space:normal;line-height:1.15}
  th,td{padding:0 10px;border-bottom:1px solid #f0f2f5;white-space:nowrap;text-align:left;vertical-align:middle;overflow:hidden;text-overflow:ellipsis}
  tbody tr.r{height:30px}
  tbody tr.sp td{padding:0;border:0}
  thead th{position:sticky;top:0;z-index:3;background:#fff;font-size:10px;font-weight:600;color:var(--muted);letter-spacing:.02em;height:32px;
    cursor:pointer;user-select:none;border-bottom:1px solid var(--line)}
  thead th:hover{color:var(--text)}
  th .ar{color:var(--primary);margin-left:4px;font-size:8px}
  th.n,td.n{text-align:right}
  tbody tr.r:hover td{background:#f4f8f7}
  .cd{color:var(--muted-2)}
  .ds{font-weight:500}
  .chip{display:inline-block;font-size:10.5px;font-weight:500;background:#f1f3f6;border-radius:5px;padding:1px 6px;max-width:100%;overflow:hidden;text-overflow:ellipsis;vertical-align:middle}
  .nil{color:#c3c9d2}
  td.vq{font-weight:600}
  .dp{font-weight:700;margin-left:6px}
  .dp.pos{color:var(--warn)} .dp.neg{color:var(--err)}
  .empty{padding:48px 10px;text-align:center;color:var(--muted)}
  .empty b{display:block;color:var(--text);font-size:14px;margin-bottom:4px}
  .loading{position:fixed;inset:0;background:rgba(243,245,248,.55);display:none;align-items:center;justify-content:center;z-index:30}
  .loading.on{display:flex}
  .spin{width:30px;height:30px;border-radius:50%;border:3px solid var(--primary-50);border-top-color:var(--primary);animation:sp .8s linear infinite}
  @keyframes sp{to{transform:rotate(360deg)}}

  .foot{text-align:center;font-size:10.5px;color:var(--muted-2)}
  .foot a{color:inherit;cursor:pointer;text-decoration:underline}
  .toast{position:fixed;left:50%;bottom:18px;transform:translate(-50%,20px);background:#1f2937;color:#fff;padding:9px 14px;border-radius:9px;
    font-size:12px;box-shadow:0 10px 25px rgba(0,0,0,.25);opacity:0;pointer-events:none;transition:all .2s;max-width:90vw;z-index:50}
  .toast.show{opacity:1;transform:translate(-50%,0)}
  .toast.err{background:var(--err)}
  .ov{position:fixed;inset:0;background:rgba(15,23,42,.45);display:none;align-items:center;justify-content:center;z-index:40;padding:16px}
  .ov.open{display:flex}
  .modal{background:#fff;border-radius:12px;width:min(900px,100%);padding:14px;display:flex;flex-direction:column;gap:8px;max-height:92vh}
  .modal.sm{width:min(560px,100%)}
  .modal p{margin:0;color:var(--muted);font-size:11.5px}
  .modal textarea{width:100%;height:55vh;font:11.5px/1.4 Consolas,"Courier New",monospace;border:1px solid var(--line);border-radius:8px;padding:10px}
  .modal .q{height:32px;border:1px solid var(--line);border-radius:8px;padding:0 10px}
  .tlist{overflow:auto;max-height:46vh;border:1px solid var(--line);border-radius:8px}
  .tlist label{display:flex;align-items:center;gap:8px;padding:6px 10px;border-bottom:1px solid var(--line-soft);cursor:pointer}
  .tlist label:hover{background:#f6f9fb}
  .tlist label b{min-width:44px}
  .tlist label small{margin-left:auto;color:var(--muted-2)}
  .mrow{display:flex;gap:8px;align-items:center}
  .mrow .sp{flex:1}

  @media (max-width:1100px){ .kpis{grid-template-columns:repeat(2,minmax(0,1fr))} .row2{grid-template-columns:1fr} }
  @media (max-width:640px){ .app{padding:6px} .hero p{display:none} .kpis,.abc{grid-template-columns:1fr} .bar .info{margin-left:0;width:100%} }
  @media (prefers-reduced-motion:reduce){*{transition:none!important;animation:none!important}}
</style>
</head>
<body>
<div class="app">
  <header class="hero">
    <img class="logo" src="data:image/png;base64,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" alt="Agrisan" width="64" height="64">
    <div class="ttl">
      <h1>Gestão de Estoque e Inventários</h1>
      <p id="sub">Posição valorizada, curva ABC, ajustes e inventários</p>
    </div>
    <div class="ctl">
      <label class="fld"><span>Empresa</span><select id="fEmp" aria-label="Empresa"></select></label>
      <label class="fld"><span>Local</span><select id="fLoc" aria-label="Local"></select></label>
      <label class="fld"><span>Grupo de produtos</span><select id="fGrp" aria-label="Grupo de produtos"></select></label>
      <label class="fld"><span>Ajustes de</span><input id="fDe" type="month" aria-label="Início do período de análise"></label>
      <label class="fld"><span>Até</span><input id="fAte" type="month" aria-label="Fim do período de análise"></label>
      <button class="hbtn" id="btnAtu" type="button" title="Recarregar">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-2.6-6.4"/><path d="M21 4v5h-5"/></svg>Atualizar
      </button>
    </div>
  </header>

  <section class="kpis" id="kpis" aria-label="Indicadores"></section>

  <section class="row2">
    <div class="card">
      <div class="chd">
        <h2>Evolução mensal de ajustes</h2>
        <div class="lg"><span style="--c:var(--warn)">Sobras (para cima)</span><span style="--c:var(--err)">Faltas (para baixo)</span></div>
        <span class="sp"></span>
        <div class="seg" id="segMet" role="group" aria-label="Métrica dos ajustes">
          <button type="button" data-m="vlr" aria-pressed="true">R$</button>
          <button type="button" data-m="itens" aria-pressed="false">Itens</button>
          <button type="button" data-m="qtd" aria-pressed="false">Unidades</button>
        </div>
      </div>
      <div class="chart" id="chAj"></div>
    </div>
    <div class="card">
      <div class="chd">
        <h2>Itens inventariados por mês</h2>
        <div class="lg"><span style="--c:var(--primary)">Contados</span><span style="--c:var(--pend)">Só na cópia (não contados)</span></div>
      </div>
      <p class="expl" id="explInv"></p>
      <div class="chart" id="chInv"></div>
    </div>
  </section>

  <section class="panel">
    <div class="abc" id="abc" aria-label="Curva ABC"></div>
    <div class="bar">
      <h2>Posição atual</h2>
      <label class="search">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg>
        <input id="q" type="search" placeholder="Produto, código, controle, local..." autocomplete="off" aria-label="Buscar na posição">
      </label>
      <span id="chipAbc"></span>
      <span class="info" id="info"></span>
      <button class="btn" id="btnExp" type="button">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v12M7 10l5 5 5-5M5 21h14"/></svg>Exportar
      </button>
    </div>
    <div class="wrap" id="wrap"><div id="tbl"></div></div>
  </section>

  <div class="foot"><span id="footInfo"></span> · <a id="lnkDiag">ver retorno das consultas</a></div>
</div>

<div class="loading" id="load"><div class="spin"></div></div>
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
    MAX_LINHAS: 30000,        //MAXIMO DE LINHAS DA POSICAO LIDAS DO BANCO
    ROWH: 30,                 //ALTURA FIXA DA LINHA (ROLAGEM VIRTUAL) - IGUAL AO CSS tbody tr.r
    FONTE: 'auto',            //'auto' | 'executeQuery' | 'dbexplorer'
    VALOR_AJUSTE: 'custo',    //'custo' = QTDNEG x CUSTO S/ ICMS VIGENTE NA DTNEG | 'vlrunit' = QTDNEG x ITE.VLRUNIT
    PREF_TOPS: 'AD_HBTOPSGERINV'  //PREFERENCIA (TSIPAR) COM AS TOPs DE AJUSTE DE INVENTARIO, EX.: 18,19,48,49,52,132
  };

  //PREENCHIDO PELA DETECCAO DE COLUNAS (SQL.colunas)
  var META = {dtcopia:false, contfinal:false, colCusto:'CUSSEMICM'};

  /* =========================================================================
     UTILITARIOS
     ========================================================================= */
  var $ = function(id){ return document.getElementById(id); };
  var DEMO = typeof window.executeQuery !== 'function';
  function int(v){ var n = parseInt(v, 10); if(isNaN(n)) throw new Error('Valor numérico inválido: ' + v); return n; }
  function vazio(v){ return v === null || v === undefined || v === ''; }
  function num(v){ var n = typeof v === 'number' ? v : parseFloat(String(vazio(v) ? '' : v).replace(',', '.')); return isNaN(n) ? 0 : n; }
  function esc(v){ if(vazio(v)) return ''; return String(v).replace(/[&<>"']/g, function(c){ return {'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]; }); }
  var ACENTOS = new RegExp('[' + String.fromCharCode(0x300) + '-' + String.fromCharCode(0x36f) + ']', 'g');
  function norm(s){ return String(s || '').normalize('NFD').replace(ACENTOS, '').toLowerCase(); }
  function pad(n){ return (n < 10 ? '0' : '') + n; }
  var MENOS = String.fromCharCode(0x2212), SETA_UP = String.fromCharCode(0x25B2), SETA_DN = String.fromCharCode(0x25BC), MEIO = String.fromCharCode(0xB7), TRACO = String.fromCharCode(0x2014);
  var fmtQ = new Intl.NumberFormat('pt-BR', {maximumFractionDigits:3});
  var fmtI = new Intl.NumberFormat('pt-BR', {maximumFractionDigits:0});
  var fmtP = new Intl.NumberFormat('pt-BR', {minimumFractionDigits:1, maximumFractionDigits:1});
  var fmtR = new Intl.NumberFormat('pt-BR', {style:'currency', currency:'BRL'});
  var fmtC = new Intl.NumberFormat('pt-BR', {notation:'compact', maximumFractionDigits:1});
  var fmtCu = new Intl.NumberFormat('pt-BR', {minimumFractionDigits:2, maximumFractionDigits:4});
  function rs(v){ return fmtR.format(v); }
  function rsC(v){ return 'R$ ' + fmtC.format(v); }
  function sinal(v, f){ return (v > 0 ? '+' : v < 0 ? MENOS : '') + f(Math.abs(v)); }
  var MES_NOME = ['jan','fev','mar','abr','mai','jun','jul','ago','set','out','nov','dez'];
  function mesLbl(ym){ return MES_NOME[+ym.substring(5, 7) - 1] + '/' + ym.substring(2, 4); }
  function mesAdd(ym, n){ var y = +ym.substring(0, 4), m = +ym.substring(5, 7) - 1 + n; y += Math.floor(m / 12); m = ((m % 12) + 12) % 12; return y + '-' + pad(m + 1); }
  function meses(de, ate){ var out = [], m = de, g = 0; while(m <= ate && g++ < 120){ out.push(m); m = mesAdd(m, 1); } return out; }
  function ym1(ym){ if(!/^\d{4}-\d{2}$/.test(ym)) throw new Error('Mês inválido: ' + ym); return ym.replace('-', '') + '01'; }
  function dt(s){ if(!/^\d{8}$/.test(s)) throw new Error('Data inválida: ' + s); return "TO_DATE('" + s + "', 'YYYYMMDD')"; }
  function dKey(s){ return new Date(+s.substring(0, 4), +s.substring(4, 6) - 1, +s.substring(6, 8)); }
  function dBr(s){ return s ? s.substring(6, 8) + '/' + s.substring(4, 6) + '/' + s.substring(0, 4) : ''; }

  var toastT;
  function toast(msg, err){
    var t = $('toast'); t.textContent = msg; t.className = 'toast show' + (err ? ' err' : '');
    clearTimeout(toastT); toastT = setTimeout(function(){ t.className = 'toast'; }, err ? 7000 : 3200);
  }
  var nBusy = 0;
  function busy(on){ nBusy = Math.max(0, nBusy + (on ? 1 : -1)); $('load').classList.toggle('on', nBusy > 0); }

  /* =========================================================================
     CONSULTA: executeQuery (SANKHYA) COM FALLBACK PARA DbExplorerSP (MESMA LEITURA DA TELA OPERACIONAL)
     ========================================================================= */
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
  var RET = window.GESTEST_RETORNOS = {};
  function runQuery(nome, sql, ctx){
    return new Promise(function(resolve, reject){
      if(DEMO){ RET[nome] = {sql: sql, fonte: 'demo', bruto: null, erro: null}; setTimeout(function(){ resolve(Mock.query(nome, ctx || {})); }, 200); return; }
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
     ESTADO
     ========================================================================= */
  var hoje = new Date();
  var mesAtual = hoje.getFullYear() + '-' + pad(hoje.getMonth() + 1);
  var state = {
    emp: '', loc: '', grp: '', ate: mesAtual, de: mesAdd(mesAtual, -11),
    tops: [], prefOk: null, metrica: 'vlr',
    rows: [], truncado: false, totLinhas: 0, vlrGeral: 0, posKey: '',
    invs: [], ajm: [], acc: null, ult: {}, invItem: {},
    view: [], q: '', abc: '', sort: {k:'qtd', dir:-1}
  };
  function periodo(){
    var n = meses(state.de, state.ate).length;
    return {n: n, ini: ym1(state.de), fim: ym1(mesAdd(state.ate, 1)), pIni: ym1(mesAdd(state.de, -n)), meses: meses(state.de, state.ate)};
  }

  /* =========================================================================
     CONSULTAS (ORACLE)
     ========================================================================= */
  //FILTROS GLOBAIS. LOCAL E GRUPO INCLUEM OS FILHOS DA HIERARQUIA (CODLOCALPAI / CODGRUPAI)
  function fEmp(col){ return state.emp ? "\n   AND " + col + " = " + int(state.emp) : ''; }
  function fLoc(col){ return state.loc ? "\n   AND " + col + " IN (SELECT L.CODLOCAL FROM TGFLOC L START WITH L.CODLOCAL = " + int(state.loc) + " CONNECT BY NOCYCLE PRIOR L.CODLOCAL = L.CODLOCALPAI)" : ''; }
  function fGrp(col){
    return state.grp ? "\n   AND " + col + " IN (SELECT P.CODPROD FROM TGFPRO P WHERE P.CODGRUPOPROD IN (SELECT G.CODGRUPOPROD FROM TGFGRU G START WITH G.CODGRUPOPROD = "
      + int(state.grp) + " CONNECT BY NOCYCLE PRIOR G.CODGRUPOPROD = G.CODGRUPAI))" : '';
  }
  function topsIn(){ return state.tops.map(int).join(', '); }
  function custoNaData(dataCol){
    //CUSTO S/ ICMS MAIS RECENTE ATE A DATA (KEEP DENSE_RANK LAST = REGISTRO DE MAIOR DTATUAL)
    return "(SELECT MAX(C2." + META.colCusto + ") KEEP (DENSE_RANK LAST ORDER BY C2.DTATUAL) FROM TGFCUS C2"
      + " WHERE C2.CODEMP = CAB.CODEMP AND C2.CODPROD = ITE.CODPROD AND C2.DTATUAL <= " + dataCol + ")";
  }
  //ITENS DE AJUSTE DO PERIODO (BASE DOS DOIS SQL DE AJUSTE)
  function ajusteItens(p, extra){
    var vlr = CFG.VALOR_AJUSTE === 'vlrunit' ? "NVL(ITE.VLRUNIT, 0)" : "NVL(" + custoNaData('CAB.DTNEG') + ", NVL(ITE.VLRUNIT, 0))";
    return "SELECT CAB.NUNOTA, CAB.CODEMP, CAB.DTNEG, ITE.CODLOCALORIG AS CODLOCAL, ITE.CODPROD, ITE.CONTROLE, ITE.ATUALESTOQUE AS SENT,\n"
      + "         ITE.QTDNEG AS QTD" + (extra ? ", " + vlr + " AS CUSTO" : '') + "\n"
      + "    FROM TGFCAB CAB\n"
      + "   INNER JOIN TGFITE ITE ON ITE.NUNOTA = CAB.NUNOTA\n"
      + "   WHERE CAB.CODTIPOPER IN (" + topsIn() + ")\n"
      + "     AND CAB.STATUSNOTA = 'L'\n"
      + "     AND ITE.ATUALESTOQUE IN (1, -1)\n"
      + "     AND CAB.DTNEG >= " + dt(p.ini) + "\n"
      + "     AND CAB.DTNEG < " + dt(p.fim)
      + fEmp('CAB.CODEMP') + fLoc('ITE.CODLOCALORIG') + fGrp('ITE.CODPROD');
  }

  var SQL = {
    colunas: function(){
      return "SELECT DISTINCT TABLE_NAME, COLUMN_NAME FROM ALL_TAB_COLUMNS\n"
        + " WHERE TABLE_NAME IN ('TGFCTE', 'TGFCUS')\n"
        + "   AND COLUMN_NAME IN ('DTCOPIA', 'AD_CONTFINAL', 'CUSSEMICM', 'CUSMEDSICM')";
    },
    empresas: function(){ return "SELECT CODEMP, NOMEFANTASIA FROM TSIEMP ORDER BY CODEMP"; },
    locais: function(){ return "SELECT CODLOCAL, DESCRLOCAL FROM TGFLOC ORDER BY CODLOCAL"; },
    grupos: function(){ return "SELECT CODGRUPOPROD, DESCRGRUPOPROD FROM TGFGRU ORDER BY CODGRUPOPROD"; },
    //TOPs DE AJUSTE: PREFERENCIA DO TIPO TEXTO (TO_CHAR/SUBSTR: FUNCIONA SE TEXTO FOR CLOB OU VARCHAR)
    prefTops: function(){
      return "SELECT TO_CHAR(SUBSTR(P.TEXTO, 1, 4000)) AS TEXTO FROM TSIPAR P WHERE P.CHAVE = '" + CFG.PREF_TOPS.replace(/[^A-Z0-9_]/gi, '') + "'";
    },

    /* POSICAO ATUAL VALORIZADA + CURVA ABC POR PRODUTO (SKU), ORDENADA POR QUANTIDADE
       NIVEL 1 (V): SALDO TGFEST x CUSTO VIGENTE TGFCUS
       NIVEL 2 (W): VALOR DO PRODUTO (SOMA DAS LINHAS DO PRODUTO) E MARCA A 1a LINHA DE CADA PRODUTO
       NIVEL 3 (X): % ACUMULADO DOS PRODUTOS ORDENADOS POR VALOR DESC (RANGE: LINHAS DO MESMO PRODUTO SAO PARES)
       FINAL: CLASSE A (<= 60% OU 1o PRODUTO), B (<= 80%), C (RESTO) */
    posicao: function(){
      var custo = "SELECT C.CODEMP, C.CODPROD, MAX(C." + META.colCusto + ") KEEP (DENSE_RANK LAST ORDER BY C.DTATUAL) AS CUSTO\n"
        + "            FROM TGFCUS C\n"
        + "           WHERE C.DTATUAL <= SYSDATE" + fEmp('C.CODEMP') + fGrp('C.CODPROD') + "\n"
        + "           GROUP BY C.CODEMP, C.CODPROD";
      var pos = "SELECT E.CODEMP, E.CODLOCAL, E.CODPROD, E.CONTROLE, SUM(E.ESTOQUE) AS QTD\n"
        + "            FROM TGFEST E\n"
        + "           WHERE E.TIPO = 'P'" + fEmp('E.CODEMP') + fLoc('E.CODLOCAL') + fGrp('E.CODPROD') + "\n"
        + "           GROUP BY E.CODEMP, E.CODLOCAL, E.CODPROD, E.CONTROLE\n"
        + "          HAVING SUM(E.ESTOQUE) > 0";
      var v = "SELECT PO.CODEMP, PO.CODLOCAL, PO.CODPROD, PO.CONTROLE, PO.QTD, NVL(CU.CUSTO, 0) AS CUSTO, PO.QTD * NVL(CU.CUSTO, 0) AS VALOR\n"
        + "          FROM (" + pos + ") PO\n"
        + "          LEFT JOIN (" + custo + ") CU ON CU.CODEMP = PO.CODEMP AND CU.CODPROD = PO.CODPROD";
      var w = "SELECT V.*, SUM(V.VALOR) OVER (PARTITION BY V.CODPROD) AS VLRPROD,\n"
        + "             ROW_NUMBER() OVER (PARTITION BY V.CODPROD ORDER BY V.VALOR DESC) AS RNP\n"
        + "        FROM (" + v + ") V";
      var x = "SELECT W.*,\n"
        + "           SUM(CASE WHEN W.RNP = 1 THEN W.VLRPROD ELSE 0 END) OVER (ORDER BY W.VLRPROD DESC, W.CODPROD RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)\n"
        + "             / NULLIF(SUM(W.VALOR) OVER (), 0) * 100 AS PERC,\n"
        + "           DENSE_RANK() OVER (ORDER BY W.VLRPROD DESC, W.CODPROD) AS RKP,\n"
        + "           SUM(W.VALOR) OVER () AS VLRGERAL,\n"
        + "           COUNT(*) OVER () AS TOTLINHAS\n"
        + "      FROM (" + w + ") W";
      return "SELECT * FROM (\n"
        + "SELECT X.CODEMP, X.CODLOCAL, LOC.DESCRLOCAL, X.CODPROD, PRO.DESCRPROD, PRO.CODVOL, GRU.DESCRGRUPOPROD, X.CONTROLE,\n"
        + "       X.QTD, X.CUSTO, X.VALOR, X.VLRPROD, ROUND(X.PERC, 4) AS PERC, X.VLRGERAL, X.TOTLINHAS,\n"
        + "       CASE WHEN X.RKP = 1 OR X.PERC <= 60 THEN 'A' WHEN X.PERC <= 80 THEN 'B' ELSE 'C' END AS CURVA\n"
        + "  FROM (" + x + ") X\n"
        + " INNER JOIN TGFPRO PRO ON PRO.CODPROD = X.CODPROD\n"
        + "  LEFT JOIN TGFGRU GRU ON GRU.CODGRUPOPROD = PRO.CODGRUPOPROD\n"
        + "  LEFT JOIN TGFLOC LOC ON LOC.CODLOCAL = X.CODLOCAL\n"
        + " ORDER BY X.QTD DESC, X.CODPROD\n"
        + ") WHERE ROWNUM <= " + (CFG.MAX_LINHAS + 1);
    },

    /* INVENTARIOS (CABECALHO LOGICO = CODEMP + DTCONTAGEM) DO PERIODO ANTERIOR ATE O FIM DO PERIODO ATUAL
       ITEM = LOCAL + PRODUTO + CONTROLE + TIPO + PARCEIRO + VOLUME (MESMA LINHA DA TELA OPERACIONAL)
       QTDITENS = ITENS NA TGFCTE (COPIA OU CONTAGEM) | QTDCONTADOS = ITENS COM AO MENOS UMA CONTAGEM (SEQUENCIA > 1) */
    inventarios: function(p){
      var item = "CTE.CODLOCAL || '|' || CTE.CODPROD || '|' || CTE.CONTROLE || '|' || CTE.TIPO || '|' || CTE.CODPARC || '|' || CTE.CODVOL";
      return "SELECT CTE.CODEMP, EMP.NOMEFANTASIA, TO_CHAR(TRUNC(CTE.DTCONTAGEM), 'YYYYMMDD') AS DTCONT,\n"
        + "       COUNT(DISTINCT " + item + ") AS QTDITENS,\n"
        + "       COUNT(DISTINCT CASE WHEN CTE.SEQUENCIA > 1 THEN " + item + " END) AS QTDCONTADOS,\n"
        + (META.dtcopia ? "       TO_CHAR(MIN(TRUNC(CTE.DTCOPIA)), 'YYYYMMDD') AS DTCOPIA,\n" : '')
        + "       " + (META.contfinal ? "MAX(CASE WHEN CTE.AD_CONTFINAL = 'S' THEN 1 ELSE 0 END)" : "CASE WHEN MAX(CTE.SEQUENCIA) > 1 THEN 1 ELSE 0 END") + " AS CONCL,\n"
        + "       NVL(MAX(CASE WHEN CTE.SEQUENCIA > 1 THEN CTE.SEQUENCIA END) - 1, 0) AS QTDCONT,\n"
        + "       COUNT(DISTINCT CTE.CODPROD) AS QTDPROD\n"
        + "  FROM TGFCTE CTE\n"
        + "  LEFT JOIN TSIEMP EMP ON EMP.CODEMP = CTE.CODEMP\n"
        + " WHERE CTE.DTCONTAGEM >= " + dt(p.pIni) + "\n"
        + "   AND CTE.DTCONTAGEM < " + dt(p.fim)
        + fEmp('CTE.CODEMP') + fLoc('CTE.CODLOCAL') + fGrp('CTE.CODPROD') + "\n"
        + " GROUP BY CTE.CODEMP, EMP.NOMEFANTASIA, TRUNC(CTE.DTCONTAGEM)\n"
        + " ORDER BY 3, 1";
    },

    /* ACURACIDADE: ITENS CONTADOS NO PERIODO CUJA ULTIMA CONTAGEM = COPIA (ITEM SEM COPIA CONTA COMO DIVERGENTE) */
    acuracidade: function(p){
      var concl = META.contfinal
        ? "\n     AND (CTE.CODEMP, TRUNC(CTE.DTCONTAGEM)) IN (SELECT C2.CODEMP, TRUNC(C2.DTCONTAGEM) FROM TGFCTE C2 WHERE C2.AD_CONTFINAL = 'S'"
          + " AND C2.DTCONTAGEM >= " + dt(p.ini) + " AND C2.DTCONTAGEM < " + dt(p.fim) + ")"
        : '';
      return "SELECT COUNT(*) AS ITENS, SUM(CASE WHEN ROUND(I.QU - I.QC, 6) = 0 THEN 1 ELSE 0 END) AS OK\n"
        + "  FROM (\n"
        + "  SELECT CTE.CODEMP, CTE.DTCONTAGEM, CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE, CTE.TIPO, CTE.CODPARC, CTE.CODVOL,\n"
        + "         NVL(SUM(CASE WHEN CTE.SEQUENCIA <= 1 THEN CTE.QTDEST END), 0) AS QC,\n"
        + "         SUM(CTE.QTDEST) KEEP (DENSE_RANK LAST ORDER BY CTE.SEQUENCIA) AS QU\n"
        + "    FROM TGFCTE CTE\n"
        + "   WHERE CTE.DTCONTAGEM >= " + dt(p.ini) + "\n"
        + "     AND CTE.DTCONTAGEM < " + dt(p.fim)
        + fEmp('CTE.CODEMP') + fLoc('CTE.CODLOCAL') + fGrp('CTE.CODPROD') + concl + "\n"
        + "   GROUP BY CTE.CODEMP, CTE.DTCONTAGEM, CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE, CTE.TIPO, CTE.CODPARC, CTE.CODVOL\n"
        + "  HAVING MAX(CTE.SEQUENCIA) > 1\n"
        + "  ) I";
    },

    /* AJUSTES POR MES E SENTIDO (1 = SOBRA, -1 = FALTA) */
    ajustes: function(p){
      return "SELECT TO_CHAR(A.DTNEG, 'YYYY-MM') AS MES, A.SENT, COUNT(DISTINCT A.NUNOTA) AS DOCS, COUNT(*) AS ITENS,\n"
        + "       SUM(A.QTD) AS QTD, SUM(A.QTD * A.CUSTO) AS VLR\n"
        + "  FROM (\n  " + ajusteItens(p, true) + "\n  ) A\n"
        + " GROUP BY TO_CHAR(A.DTNEG, 'YYYY-MM'), A.SENT\n"
        + " ORDER BY 1, 2";
    },

    /* INVENTARIOS DO PERIODO POR EMPRESA + LOCAL + PRODUTO + CONTROLE (COLUNA "QTD. INVENTARIOS NO PERIODO")
       CONTA AS DATAS DE INVENTARIO EM QUE O ITEM ENTROU NA COPIA OU FOI CONTADO (ESTOQUE PROPRIO) */
    invItem: function(p){
      return "SELECT CTE.CODEMP, CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE,\n"
        + "       COUNT(DISTINCT TRUNC(CTE.DTCONTAGEM)) AS QTDINV,\n"
        + "       COUNT(DISTINCT CASE WHEN CTE.SEQUENCIA > 1 THEN TRUNC(CTE.DTCONTAGEM) END) AS QTDINVCONT\n"
        + "  FROM TGFCTE CTE\n"
        + " WHERE CTE.TIPO = 'P'\n"
        + "   AND CTE.DTCONTAGEM >= " + dt(p.ini) + "\n"
        + "   AND CTE.DTCONTAGEM < " + dt(p.fim)
        + fEmp('CTE.CODEMP') + fLoc('CTE.CODLOCAL') + fGrp('CTE.CODPROD') + "\n"
        + " GROUP BY CTE.CODEMP, CTE.CODLOCAL, CTE.CODPROD, CTE.CONTROLE";
    },

    /* AJUSTES DO PERIODO POR EMPRESA + LOCAL + PRODUTO + CONTROLE: QUANTIDADE DE NOTAS E O ULTIMO (DATA E SENTIDO) */
    ultAjuste: function(p){
      return "SELECT A.CODEMP, A.CODLOCAL, A.CODPROD, A.CONTROLE,\n"
        + "       COUNT(DISTINCT A.NUNOTA) AS QTDAJ,\n"
        + "       TO_CHAR(MAX(A.DTNEG), 'YYYYMMDD') AS DTK,\n"
        + "       MAX(A.SENT) KEEP (DENSE_RANK LAST ORDER BY A.DTNEG, A.NUNOTA) AS SENT,\n"
        + "       SUM(A.QTD) KEEP (DENSE_RANK LAST ORDER BY A.DTNEG, A.NUNOTA) AS QTD\n"
        + "  FROM (\n  " + ajusteItens(p, false) + "\n  ) A\n"
        + " GROUP BY A.CODEMP, A.CODLOCAL, A.CODPROD, A.CONTROLE";
    }
  };

  /* =========================================================================
     CARGA
     ========================================================================= */
  function opcoes(sel, rows, cod, desc, todos, atual){
    sel.innerHTML = '<option value="">' + todos + '</option>' + rows.map(function(r){
      var v = String(r[cod]);
      return '<option value="' + esc(v) + '"' + (v === atual ? ' selected' : '') + '>' + esc(v) + ' - ' + esc(r[desc] || '') + '</option>';
    }).join('');
  }

  function carregarMeta(){
    busy(true);
    var colunas = runQuery('colunas', SQL.colunas()).then(function(rows){
      var tem = {};
      rows.forEach(function(r){ tem[String(r.TABLE_NAME).toUpperCase() + '.' + String(r.COLUMN_NAME).toUpperCase()] = 1; });
      if(rows.length){
        META.dtcopia = !!tem['TGFCTE.DTCOPIA'];
        META.contfinal = !!tem['TGFCTE.AD_CONTFINAL'];
        META.colCusto = tem['TGFCUS.CUSSEMICM'] ? 'CUSSEMICM' : tem['TGFCUS.CUSMEDSICM'] ? 'CUSMEDSICM' : 'CUSSEMICM';
      }
    }).catch(function(e){ toast('Dicionário indisponível, usando padrões: ' + e.message, true); });
    var emp = runQuery('empresas', SQL.empresas()).then(function(r){ opcoes($('fEmp'), r, 'CODEMP', 'NOMEFANTASIA', 'Todas', state.emp); });
    var loc = runQuery('locais', SQL.locais()).then(function(r){ opcoes($('fLoc'), r, 'CODLOCAL', 'DESCRLOCAL', 'Todos', state.loc); });
    var grp = runQuery('grupos', SQL.grupos()).then(function(r){ opcoes($('fGrp'), r, 'CODGRUPOPROD', 'DESCRGRUPOPROD', 'Todos', state.grp); });
    var tops = runQuery('prefTops', SQL.prefTops()).then(function(r){
      //SO NUMEROS (SEPARADOR LIVRE: VIRGULA, PONTO E VIRGULA, ESPACO), SEM REPETIR
      var vistos = {};
      state.tops = String(r.length && !vazio(r[0].TEXTO) ? r[0].TEXTO : '').split(/[^0-9]+/).filter(function(t){
        if(!t || vistos[t]) return false; vistos[t] = 1; return true;
      });
      state.prefOk = r.length > 0;
    }).catch(function(e){ state.tops = []; state.prefOk = false; toast('Preferência ' + CFG.PREF_TOPS + ': ' + e.message, true); });
    return Promise.all([colunas, emp, loc, grp, tops]).then(function(){ busy(false); rodape(); return carregarDados(); },
      function(e){ busy(false); toast(e.message, true); });
  }
  function msgSemTops(){
    return state.prefOk === false ? 'Preferência ' + CFG.PREF_TOPS + ' não encontrada' : 'Preferência ' + CFG.PREF_TOPS + ' sem TOPs';
  }

  function carregarDados(){
    var p;
    try{ p = periodo(); }catch(e){ toast(e.message, true); return; }
    var posKey = [state.emp, state.loc, state.grp].join('|');
    var temTops = state.tops.length > 0;
    var ctx = {p: p, emp: state.emp};
    busy(true);
    var jobs = [];
    if(posKey !== state.posKey || !state.rows.length){
      jobs.push(runQuery('posicao', SQL.posicao(), ctx).then(function(rows){
        state.truncado = rows.length > CFG.MAX_LINHAS;
        if(state.truncado) rows = rows.slice(0, CFG.MAX_LINHAS);
        state.rows = rows.map(prepLinha);
        state.totLinhas = rows.length ? num(rows[0].TOTLINHAS) : 0;
        state.vlrGeral = rows.length ? num(rows[0].VLRGERAL) : 0;
        state.posKey = posKey;
        if(state.truncado) toast('Posição com mais de ' + fmtI.format(CFG.MAX_LINHAS) + ' linhas: tabela e curva ABC limitadas (o valor total continua exato).', true);
      }).catch(function(e){ state.rows = []; state.posKey = ''; erroTabela(e.message); toast(e.message, true); }));
    }
    jobs.push(runQuery('inventarios', SQL.inventarios(p), ctx).then(function(r){ state.invs = r; })
      .catch(function(e){ state.invs = null; toast(e.message, true); }));
    jobs.push(runQuery('acuracidade', SQL.acuracidade(p), ctx).then(function(r){ state.acc = r[0] || {ITENS:0, OK:0}; })
      .catch(function(e){ state.acc = null; toast(e.message, true); }));
    jobs.push(runQuery('invItem', SQL.invItem(p), ctx).then(function(r){
      var m = {};
      r.forEach(function(u){ m[chave(u)] = u; });
      state.invItem = m;
    }).catch(function(e){ state.invItem = null; toast(e.message, true); }));
    if(temTops){
      jobs.push(runQuery('ajustes', SQL.ajustes(p), ctx).then(function(r){ state.ajm = r; })
        .catch(function(e){ state.ajm = null; toast(e.message, true); }));
      jobs.push(runQuery('ultAjuste', SQL.ultAjuste(p), ctx).then(function(r){
        var m = {};
        r.forEach(function(u){ m[chave(u)] = u; });
        state.ult = m;
      }).catch(function(e){ state.ult = {}; toast(e.message, true); }));
    }else{ state.ajm = []; state.ult = {}; }
    return Promise.all(jobs).then(function(){
      var ii = state.invItem || {};
      state.rows.forEach(function(r){
        var u = state.ult[r._k], v = ii[r._k];
        r._ud = u ? String(u.DTK) : ''; r._us = u ? num(u.SENT) : 0; r._uq = u ? num(u.QTD) : 0; r._na = u ? num(u.QTDAJ) : 0;
        r._ni = v ? num(v.QTDINV) : 0; r._nic = v ? num(v.QTDINVCONT) : 0;
      });
      renderTudo();
    }).then(function(){ busy(false); }, function(e){ busy(false); toast(e.message, true); });
  }

  function ctl(v){ return String(vazio(v) ? '' : v).trim(); }
  function chave(r){ return r.CODEMP + '|' + r.CODLOCAL + '|' + r.CODPROD + '|' + ctl(r.CONTROLE); }
  function prepLinha(r){
    r._k = chave(r); r._q = num(r.QTD); r._c = num(r.CUSTO); r._v = num(r.VALOR); r._p = num(r.PERC); r._vp = num(r.VLRPROD);
    r._ctl = ctl(r.CONTROLE); r._cv = String(r.CURVA || 'C');
    return r;
  }

  /* =========================================================================
     AGREGACOES
     ========================================================================= */
  function agrAjustes(){
    var p = periodo(), por = {};
    p.meses.forEach(function(m){ por[m] = {m:m, sob:{docs:0, itens:0, qtd:0, vlr:0}, fal:{docs:0, itens:0, qtd:0, vlr:0}}; });
    (state.ajm || []).forEach(function(r){
      var o = por[String(r.MES)]; if(!o) return;
      var s = num(r.SENT) > 0 ? o.sob : o.fal;
      s.docs += num(r.DOCS); s.itens += num(r.ITENS); s.qtd += Math.abs(num(r.QTD)); s.vlr += Math.abs(num(r.VLR));
    });
    return p.meses.map(function(m){ return por[m]; });
  }
  function agrInventarios(){
    var p = periodo(), ini = p.ini, por = {}, atual = [], ant = [];
    p.meses.forEach(function(m){ por[m] = {m:m, concl:0, pend:0, itens:0, cont:0, emp:{}, dur:[]}; });
    (state.invs || []).forEach(function(r){
      var d = String(r.DTCONT), ok = num(r.CONCL) === 1;
      if(d < ini){ if(ok) ant.push(r); return; }
      var m = d.substring(0, 4) + '-' + d.substring(4, 6), o = por[m]; if(!o) return;
      if(ok){ o.concl++; atual.push(r); } else o.pend++;
      var ni = num(r.QTDITENS), nc = num(r.QTDCONTADOS);
      o.itens += ni; o.cont += nc;
      var e = o.emp[r.CODEMP] = o.emp[r.CODEMP] || {nome:r.NOMEFANTASIA || '', concl:0, pend:0, itens:0, cont:0};
      e[ok ? 'concl' : 'pend']++; e.itens += ni; e.cont += nc;
      if(META.dtcopia && r.DTCOPIA){ o.dur.push(Math.max(0, Math.round((dKey(d) - dKey(String(r.DTCOPIA))) / 86400000))); }
    });
    //MEDIA DE DIAS ENTRE INVENTARIOS CONCLUIDOS CONSECUTIVOS DA MESMA EMPRESA
    var porEmp = {}, gaps = [];
    atual.forEach(function(r){ (porEmp[r.CODEMP] = porEmp[r.CODEMP] || []).push(dKey(String(r.DTCONT))); });
    Object.keys(porEmp).forEach(function(e){
      var ds = porEmp[e].sort(function(a, b){ return a - b; });
      for(var i = 1; i < ds.length; i++) gaps.push((ds[i] - ds[i - 1]) / 86400000);
    });
    return {meses: p.meses.map(function(m){ return por[m]; }), atual: atual.length, ant: ant.length,
      gap: gaps.length ? gaps.reduce(function(a, b){ return a + b; }, 0) / gaps.length : null};
  }
  function agrAbc(){
    var prods = {}, cls = {A:{n:0, v:0}, B:{n:0, v:0}, C:{n:0, v:0}}, tot = 0;
    state.rows.forEach(function(r){
      tot += r._v;
      if(!prods[r.CODPROD]){ prods[r.CODPROD] = 1; cls[r._cv].n++; }
      cls[r._cv].v += r._v;
    });
    return {cls: cls, nProd: Object.keys(prods).length, tot: tot};
  }

  /* =========================================================================
     RENDER: KPIs
     ========================================================================= */
  function renderKpis(aj, inv){
    var sob = 0, fal = 0, sobQ = 0, falQ = 0;
    aj.forEach(function(m){ sob += m.sob.vlr; fal += m.fal.vlr; sobQ += m.sob.qtd; falQ += m.fal.qtd; });
    var abc = agrAbc();
    var cards = [];
    cards.push({l:'Valor total em estoque', c:'var(--primary)', v:rs(state.vlrGeral),
      s:[fmtI.format(abc.nProd) + ' SKUs ' + MEIO + ' ' + fmtI.format(state.totLinhas) + ' posições (local/controle)', 'custo médio s/ ICMS ' + MEIO + ' posição atual']});

    var dHtml = '';
    if(state.invs === null) dHtml = 'consulta indisponível';
    else{
      if(inv.ant > 0){
        var var_ = (inv.atual - inv.ant) / inv.ant * 100;
        dHtml = '<span class="dl ' + (var_ >= 0 ? 'up' : 'dn') + '"><i>' + (var_ >= 0 ? SETA_UP : SETA_DN) + '</i>' + sinal(var_, fmtP.format) + '%</span> vs período anterior (' + fmtI.format(inv.ant) + ')';
      }else dHtml = inv.atual ? 'sem inventários no período anterior' : 'nenhum inventário concluído';
    }
    cards.push({l:'Inventários concluídos', c:'var(--primary)', v:state.invs === null ? TRACO : fmtI.format(inv.atual) + '<small>em ' + periodo().n + ' meses</small>', raw:true,
      sHtml:[dHtml, esc(inv.gap === null ? 'média entre inventários: ' + TRACO : 'média de ' + fmtI.format(Math.round(inv.gap)) + ' dias entre inventários (por empresa)')]});

    if(!state.tops.length) cards.push({l:'Saldo líquido de ajustes', c:'var(--warn)', v:TRACO, s:[msgSemTops(), 'cadastre as TOPs de ajuste na preferência']});
    else if(state.ajm === null) cards.push({l:'Saldo líquido de ajustes', c:'var(--warn)', v:TRACO, s:['consulta indisponível', '']});
    else cards.push({l:'Saldo líquido de ajustes', c:'var(--warn)', v:sinal(sob - fal, rs) + '<small>' + sinal(sobQ - falQ, fmtQ.format) + ' un</small>', raw:true,
      s:['sobras ' + rs(sob) + ' ' + MEIO + ' faltas ' + rs(fal), 'unidades: +' + fmtQ.format(sobQ) + ' / ' + MENOS + fmtQ.format(falQ)]});

    var acc = state.acc, ai = acc ? num(acc.ITENS) : 0, ao = acc ? num(acc.OK) : 0;
    var bruto = state.vlrGeral ? (sob + fal) / state.vlrGeral * 100 : null;
    cards.push({l:'Acuracidade de estoque', c:'var(--primary)', v:acc === null ? TRACO : ai ? fmtP.format(ao / ai * 100) + '%' : TRACO,
      s:[acc === null ? 'consulta indisponível' : ai ? fmtI.format(ao) + ' de ' + fmtI.format(ai) + ' itens contados sem divergência' : 'nenhum item contado no período',
        bruto === null || !state.tops.length ? (META.contfinal ? 'só inventários concluídos' : 'itens com ao menos 1 contagem') : 'ajustes brutos = ' + fmtP.format(bruto) + '% do valor em estoque']});

    $('kpis').innerHTML = cards.map(function(k){
      var subs = k.sHtml || k.s.map(esc);
      return '<div class="kpi" style="--c:' + k.c + '"><span class="l">' + esc(k.l) + '</span><span class="v">' + (k.raw ? k.v : esc(k.v)) + '</span>'
        + subs.map(function(s){ return '<span class="s">' + (s || '&nbsp;') + '</span>'; }).join('') + '</div>';
    }).join('');
  }

  /* =========================================================================
     RENDER: GRAFICOS (SVG DESENHADO A MAO, SEM BIBLIOTECA EXTERNA)
     ========================================================================= */
  function niceStep(span, n){
    if(span <= 0) return 1;
    var raw = span / n, mag = Math.pow(10, Math.floor(Math.log10(raw))), f = raw / mag;
    return (f <= 1 ? 1 : f <= 2 ? 2 : f <= 2.5 ? 2.5 : f <= 5 ? 5 : 10) * mag;
  }
  //BARRA COM PONTA DE DADO ARREDONDADA (4px) E BASE RETA NA LINHA DE BASE
  function barra(x, yBase, yFim, w, cor){
    var h = Math.abs(yFim - yBase); if(h < 0.5) return '';
    var r = Math.min(4, w / 2, h), up = yFim < yBase, y0 = up ? yFim : yBase, y1 = up ? yBase : yFim;
    var d = up
      ? 'M' + x + ',' + y1 + 'V' + (y0 + r) + 'Q' + x + ',' + y0 + ' ' + (x + r) + ',' + y0 + 'H' + (x + w - r) + 'Q' + (x + w) + ',' + y0 + ' ' + (x + w) + ',' + (y0 + r) + 'V' + y1 + 'Z'
      : 'M' + x + ',' + y0 + 'V' + (y1 - r) + 'Q' + x + ',' + y1 + ' ' + (x + r) + ',' + y1 + 'H' + (x + w - r) + 'Q' + (x + w) + ',' + y1 + ' ' + (x + w) + ',' + (y1 - r) + 'V' + y0 + 'Z';
    return '<path d="' + d + '" fill="' + cor + '"/>';
  }
  function msgChart(el, titulo, texto){
    el.innerHTML = '<div class="msg"><b>' + esc(titulo) + '</b>' + esc(texto) + '</div>';
  }
  function eixoX(meses, x0, bw, H, mb){
    var passo = meses.length > 18 ? 3 : meses.length > 12 ? 2 : 1, s = '';
    meses.forEach(function(m, i){ if(i % passo === 0) s += '<text class="ax" x="' + (x0 + bw * i + bw / 2) + '" y="' + (H - mb + 15) + '" text-anchor="middle">' + mesLbl(m) + '</text>'; });
    return s;
  }
  //LIGA O TOOLTIP: CADA FAIXA (.hit[data-i]) MOSTRA O CONTEUDO DE html(i)
  function ligarTip(el, html){
    var tip = el.querySelector('.tip'), svg = el.querySelector('svg');
    if(!svg) return;
    svg.addEventListener('mousemove', function(e){
      var h = e.target.closest('.hit'); if(!h){ esconder(); return; }
      [].forEach.call(svg.querySelectorAll('.hit.on'), function(x){ if(x !== h) x.classList.remove('on'); });
      h.classList.add('on');
      tip.innerHTML = html(int(h.getAttribute('data-i')));
      tip.classList.add('on');
      var rc = el.getBoundingClientRect(), x = e.clientX - rc.left, y = e.clientY - rc.top, tw = tip.offsetWidth, th = tip.offsetHeight;
      tip.style.left = Math.max(0, Math.min(rc.width - tw, x + 14 + tw > rc.width ? x - tw - 14 : x + 14)) + 'px';
      tip.style.top = Math.max(0, Math.min(rc.height - th, y - th / 2)) + 'px';
    });
    function esconder(){ tip.classList.remove('on'); [].forEach.call(svg.querySelectorAll('.hit.on'), function(x){ x.classList.remove('on'); }); }
    svg.addEventListener('mouseleave', esconder);
  }

  var METRICA = {
    vlr:   {f: rs, ax: rsC, nome: 'valor (custo s/ ICMS)'},
    itens: {f: fmtI.format, ax: fmtC.format, nome: 'itens ajustados'},
    qtd:   {f: fmtQ.format, ax: fmtC.format, nome: 'unidades'}
  };
  function renderAjustes(aj){
    var el = $('chAj');
    if(!state.tops.length){ msgChart(el, msgSemTops(), 'Informe as TOPs de ajuste de inventário (ex.: 18,19,48) no texto da preferência ' + CFG.PREF_TOPS + ' e clique em Atualizar.'); return; }
    if(state.ajm === null){ msgChart(el, 'Erro ao carregar ajustes', 'Veja "retorno das consultas" no rodapé.'); return; }
    var k = state.metrica, M = METRICA[k];
    var maxUp = 0, maxDn = 0;
    aj.forEach(function(m){ maxUp = Math.max(maxUp, m.sob[k]); maxDn = Math.max(maxDn, m.fal[k]); });
    if(!maxUp && !maxDn){ msgChart(el, 'Sem ajustes no período', 'Nenhuma nota confirmada das TOPs ' + state.tops.join(', ') + '.'); return; }
    var W = el.clientWidth || 600, H = el.clientHeight || 236, ml = 62, mr = 6, mt = 8, mb = 22;
    var st = niceStep(maxUp + maxDn, 5), top = Math.ceil(maxUp / st) * st, bot = Math.ceil(maxDn / st) * st;
    var span = top + bot || 1, ph = H - mt - mb;
    var y = function(v){ return mt + (top - v) / span * ph; };
    var bw = (W - ml - mr) / aj.length, w = Math.max(4, Math.min(26, bw * 0.56));
    var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="Ajustes mensais: sobras e faltas">';
    for(var t = -bot; t <= top + st / 2; t += st){
      var yy = y(t);
      s += '<line class="' + (Math.abs(t) < st / 1e6 ? 'zero' : 'grid') + '" x1="' + ml + '" x2="' + (W - mr) + '" y1="' + yy + '" y2="' + yy + '"/>';
      s += '<text class="ax" x="' + (ml - 6) + '" y="' + (yy + 3) + '" text-anchor="end">' + (t < 0 ? MENOS : '') + M.ax(Math.abs(t)) + '</text>';
    }
    aj.forEach(function(m, i){
      var x = ml + bw * i + (bw - w) / 2, y0 = y(0);
      s += '<rect class="hit" data-i="' + i + '" x="' + (ml + bw * i) + '" y="' + mt + '" width="' + bw + '" height="' + ph + '"/>';
      s += barra(x, y0 - 1, y(m.sob[k]), w, 'var(--warn)');
      s += barra(x, y0 + 1, y(-m.fal[k]), w, 'var(--err)');
    });
    s += eixoX(aj.map(function(m){ return m.m; }), ml, bw, H, mb) + '</svg><div class="tip"></div>';
    el.innerHTML = s;
    //HIT POR CIMA DAS BARRAS NAO BLOQUEIA (FUNDO TRANSPARENTE); BARRAS NAO RECEBEM EVENTO
    [].forEach.call(el.querySelectorAll('path'), function(p){ p.style.pointerEvents = 'none'; });
    ligarTip(el, function(i){
      var m = aj[i], sal = m.sob[k] - m.fal[k];
      return '<h4>' + mesLbl(m.m) + ' ' + MEIO + ' ' + esc(M.nome) + '</h4>'
        + '<div class="tr"><span style="--c:var(--warn)">Sobras</span><b>' + M.f(m.sob[k]) + '</b></div>'
        + '<div class="tr"><span style="--c:var(--err)">Faltas</span><b>' + M.f(m.fal[k]) + '</b></div>'
        + '<div class="tr tt"><span>Saldo líquido</span><b>' + sinal(sal, M.f) + '</b></div>'
        + '<div class="nt">' + fmtI.format(m.sob.docs + m.fal.docs) + ' notas ' + MEIO + ' ' + fmtI.format(m.sob.itens + m.fal.itens) + ' itens</div>';
    });
  }

  function renderInventarios(inv){
    /* CADA BARRA = ITENS (LOCAL + PRODUTO + CONTROLE) QUE ENTRARAM NOS INVENTARIOS DO MES (TGFCTE, PELA DTCONTAGEM):
       VERDE = ITENS COM AO MENOS UMA CONTAGEM | CINZA = ITENS QUE SO ESTAO NA COPIA (NINGUEM CONTOU).
       SE O MESMO ITEM ESTA EM 2 INVENTARIOS DO MES, CONTA 2 VEZES (SOMA DOS INVENTARIOS). */
    var el = $('chInv');
    var totI = 0, totC = 0, totInv = 0;
    inv.meses.forEach(function(m){ totI += m.itens; totC += m.cont; totInv += m.concl + m.pend; });
    $('explInv').innerHTML = 'Cada barra soma os itens (produto + local + controle) dos inventários do mês na TGFCTE: <b>contados</b> tiveram ao menos uma contagem; '
      + '<b>só na cópia</b> entraram na cópia de estoque mas não foram contados. '
      + (totI ? 'No período: ' + fmtI.format(totInv) + ' inventários, ' + fmtI.format(totI) + ' itens, ' + fmtP.format(totC / totI * 100) + '% contados.' : '');
    if(state.invs === null){ msgChart(el, 'Erro ao carregar inventários', 'Veja "retorno das consultas" no rodapé.'); return; }
    var ms = inv.meses, max = 0;
    ms.forEach(function(m){ max = Math.max(max, m.itens); });
    if(!max){ msgChart(el, 'Nenhum item inventariado no período', 'Sem cópia de estoque ou contagem (TGFCTE) entre ' + mesLbl(state.de) + ' e ' + mesLbl(state.ate) + '.'); return; }
    var W = el.clientWidth || 400, H = el.clientHeight || 214, ml = 44, mr = 6, mt = 8, mb = 22;
    var st = Math.max(1, Math.ceil(niceStep(max, 4))), top = Math.ceil(max / st) * st, ph = H - mt - mb;
    var y = function(v){ return mt + (top - v) / top * ph; };
    var bw = (W - ml - mr) / ms.length, w = Math.max(4, Math.min(24, bw * 0.56));
    var s = '<svg viewBox="0 0 ' + W + ' ' + H + '" role="img" aria-label="Itens inventariados por mês: contados e só na cópia">';
    for(var t = 0; t <= top; t += st){
      s += '<line class="' + (t === 0 ? 'zero' : 'grid') + '" x1="' + ml + '" x2="' + (W - mr) + '" y1="' + y(t) + '" y2="' + y(t) + '"/>';
      s += '<text class="ax" x="' + (ml - 6) + '" y="' + (y(t) + 3) + '" text-anchor="end">' + fmtC.format(t) + '</text>';
    }
    ms.forEach(function(m, i){
      var x = ml + bw * i + (bw - w) / 2, so = m.itens - m.cont;
      s += '<rect class="hit" data-i="' + i + '" x="' + (ml + bw * i) + '" y="' + mt + '" width="' + bw + '" height="' + ph + '"/>';
      if(so && m.cont){
        //EMPILHADO: CONTADOS EMBAIXO (RETO), 2px DE RESPIRO, SO COPIA EM CIMA COM PONTA ARREDONDADA
        s += '<rect x="' + x + '" y="' + y(m.cont) + '" width="' + w + '" height="' + (y(0) - y(m.cont)) + '" fill="var(--primary)" style="pointer-events:none"/>';
        s += barra(x, y(m.cont) - 2, y(m.itens), w, 'var(--pend)');
      }else if(m.cont) s += barra(x, y(0), y(m.cont), w, 'var(--primary)');
      else if(so) s += barra(x, y(0), y(so), w, 'var(--pend)');
    });
    s += eixoX(ms.map(function(m){ return m.m; }), ml, bw, H, mb) + '</svg><div class="tip"></div>';
    el.innerHTML = s;
    [].forEach.call(el.querySelectorAll('path'), function(p){ p.style.pointerEvents = 'none'; });
    var nC = META.contfinal ? 'concluídos' : 'com contagem', nP = META.contfinal ? 'pendentes' : 'só cópia';
    ligarTip(el, function(i){
      var m = ms[i], emps = Object.keys(m.emp).sort(function(a, b){ return a - b; }), so = m.itens - m.cont;
      var h = '<h4>' + mesLbl(m.m) + ' ' + MEIO + ' ' + (m.concl + m.pend) + ' inventário' + (m.concl + m.pend === 1 ? '' : 's') + '</h4>'
        + '<div class="tr"><span style="--c:var(--primary)">Itens contados</span><b>' + fmtI.format(m.cont) + '</b></div>'
        + '<div class="tr"><span style="--c:var(--pend)">Só na cópia</span><b>' + fmtI.format(so) + '</b></div>'
        + '<div class="tr tt"><span>Total de itens</span><b>' + fmtI.format(m.itens) + (m.itens ? ' (' + fmtP.format(m.cont / m.itens * 100) + '% contados)' : '') + '</b></div>'
        + '<div class="tr"><span>Inventários ' + nC + ' / ' + nP + '</span><b>' + m.concl + ' / ' + m.pend + '</b></div>';
      if(emps.length){
        h += '<div class="tt"></div>' + emps.map(function(e){
          var o = m.emp[e];
          return '<div class="tr"><span>Emp ' + esc(e) + ' ' + esc(o.nome) + '</span><b>' + (o.concl + o.pend) + ' inv. ' + MEIO + ' ' + fmtI.format(o.cont) + '/' + fmtI.format(o.itens) + ' itens</b></div>';
        }).join('');
      }
      if(m.dur.length) h += '<div class="nt">duração média (cópia &rarr; contagem): ' + fmtP.format(m.dur.reduce(function(a, b){ return a + b; }, 0) / m.dur.length) + ' dias</div>';
      return h;
    });
  }

  /* =========================================================================
     RENDER: CURVA ABC
     ========================================================================= */
  var ABC_INFO = {A:{c:'var(--abc-a)', faixa:'até 60% do valor'}, B:{c:'var(--abc-b)', faixa:'60% a 80% do valor'}, C:{c:'var(--abc-c)', faixa:'80% a 100% do valor'}};
  function renderAbc(){
    var a = agrAbc();
    $('abc').innerHTML = ['A', 'B', 'C'].map(function(k){
      var c = a.cls[k], pv = a.tot ? c.v / a.tot * 100 : 0, pn = a.nProd ? c.n / a.nProd * 100 : 0;
      return '<button class="abcr" type="button" data-c="' + k + '" aria-pressed="' + (state.abc === k) + '" style="--c:' + ABC_INFO[k].c + '" title="Filtrar a tabela pela classe ' + k + '">'
        + '<span class="t"><span class="bdg ' + k + '">' + k + '</span><b>' + fmtI.format(c.n) + ' SKUs</b>(' + fmtP.format(pn) + '% dos SKUs)<span class="pc">' + fmtP.format(pv) + '%</span></span>'
        + '<span class="tk"><i style="width:' + Math.max(0, Math.min(100, pv)).toFixed(2) + '%"></i></span>'
        + '<span class="d">' + rs(c.v) + ' ' + MEIO + ' ' + ABC_INFO[k].faixa + '</span></button>';
    }).join('');
    $('chipAbc').innerHTML = state.abc ? '<span class="fchip">Classe ' + state.abc + '<button type="button" id="limpaAbc" aria-label="Remover filtro da classe">&times;</button></span>' : '';
  }

  /* =========================================================================
     RENDER: TABELA (ROLAGEM VIRTUAL)
     ========================================================================= */
  function colunas(){
    var cs = [
      {k:'abc', t:'Classe ABC', w:74},
      {k:'cod', t:'Cód. Produto', w:84, n:1},
      {k:'desc', t:'Descrição', w:null},
      {k:'ctl', t:'Controle / Lote', w:110},
      {k:'loc', t:'Local', w:150}
    ];
    if(!state.emp) cs.push({k:'emp', t:'Emp.', w:54, n:1});
    cs.push({k:'qtd', t:'Qtd. Atual', w:104, n:1}, {k:'cus', t:'Custo Méd. s/ ICMS', w:112, n:1}, {k:'vlr', t:'Valor Total (R$)', w:120, n:1},
      {k:'perc', t:'% Acum. Valor', w:84, n:1},
      {k:'ninv', t:'Qtd. Inventários no Período', w:92, n:1, tip:'Inventários (datas de contagem) do período em que o item entrou na cópia ou foi contado'},
      {k:'naj', t:'Qtd. Ajustes no Período', w:84, n:1, tip:'Notas de ajuste confirmadas das TOPs da preferência ' + CFG.PREF_TOPS + ' no período'},
      {k:'ult', t:'Último Ajuste', w:108});
    return cs;
  }
  function chaveOrd(r, k){
    switch(k){
      case 'abc': case 'perc': return r._p;
      case 'cod': return num(r.CODPROD);
      case 'desc': return norm(r.DESCRPROD);
      case 'ctl': return norm(r._ctl) || '~~~~';
      case 'loc': return num(r.CODLOCAL);
      case 'emp': return num(r.CODEMP);
      case 'qtd': return r._q;
      case 'cus': return r._c;
      case 'vlr': return r._v;
      case 'ult': return r._ud || '';
      case 'ninv': return r._ni;
      case 'naj': return r._na;
    }
    return 0;
  }
  function textoBusca(r){
    if(r._txt === undefined) r._txt = norm([r.CODPROD, r.DESCRPROD, r._ctl, r.CODLOCAL, r.DESCRLOCAL, r.DESCRGRUPOPROD, r.CODVOL].join(' '));
    return r._txt;
  }
  function montarView(){
    var k = state.sort.k, dir = state.sort.dir;
    state.view = state.rows.filter(function(r){
      if(state.abc && r._cv !== state.abc) return false;
      if(state.q && textoBusca(r).indexOf(state.q) < 0) return false;
      return true;
    }).sort(function(a, b){
      var x = chaveOrd(a, k), y = chaveOrd(b, k);
      return (x < y ? -1 : x > y ? 1 : (b._q - a._q)) * (x === y ? 1 : dir);
    });
  }
  function erroTabela(msg){ $('tbl').innerHTML = '<div class="empty"><b>Erro ao carregar a posição</b>' + esc(msg) + '</div>'; $('info').textContent = ''; }

  function renderTabela(){
    montarView();
    var v = state.view;
    $('info').textContent = fmtI.format(v.length) + ' de ' + fmtI.format(state.rows.length) + ' posições' + (state.truncado ? ' (limitado)' : '');
    if(!state.rows.length){ $('tbl').innerHTML = '<div class="empty"><b>Sem estoque</b>Nenhum saldo próprio positivo (TGFEST) para os filtros.</div>'; return; }
    if(!v.length){ $('tbl').innerHTML = '<div class="empty"><b>Nenhuma posição neste filtro</b>Tente outra busca ou remova o filtro de classe.</div>'; return; }
    var cs = colunas();
    var head = '<colgroup>' + cs.map(function(c){ return '<col' + (c.w ? ' style="width:' + c.w + 'px"' : '') + '>'; }).join('') + '</colgroup><thead><tr>'
      + cs.map(function(c){
        var ar = state.sort.k === c.k ? '<span class="ar">' + (state.sort.dir > 0 ? '&#9650;' : '&#9660;') + '</span>' : '';
        return '<th class="' + (c.n ? 'n' : '') + (c.tip ? ' wr' : '') + '" data-s="' + c.k + '"' + (c.tip ? ' title="' + esc(c.tip) + '"' : '') + '>' + c.t + ar + '</th>';
      }).join('') + '</tr></thead>';
    $('tbl').innerHTML = '<table>' + head + '<tbody id="tb"></tbody></table>';
    $('wrap').scrollTop = 0;
    pintar();
  }
  function linhaHtml(r){
    var ult = r._ud
      ? dBr(r._ud) + '<span class="dp ' + (r._us > 0 ? 'pos' : 'neg') + '" title="' + (r._us > 0 ? 'Sobra (para cima)' : 'Falta (para baixo)') + ': ' + fmtQ.format(Math.abs(r._uq)) + '">' + (r._us > 0 ? '+' : MENOS) + '</span>'
      : '<span class="nil">' + TRACO + '</span>';
    return '<tr class="r">'
      + '<td><span class="bdg ' + r._cv + '">' + r._cv + '</span></td>'
      + '<td class="n cd">' + esc(r.CODPROD) + '</td>'
      + '<td title="' + esc(r.DESCRPROD + (r.DESCRGRUPOPROD ? ' ' + MEIO + ' ' + r.DESCRGRUPOPROD : '')) + '"><span class="ds">' + esc(r.DESCRPROD) + '</span>' + (r.CODVOL ? ' <span class="cd">' + esc(r.CODVOL) + '</span>' : '') + '</td>'
      + '<td>' + (r._ctl ? '<span class="chip" title="' + esc(r._ctl) + '">' + esc(r._ctl) + '</span>' : '<span class="nil">' + TRACO + '</span>') + '</td>'
      + '<td title="' + esc(r.CODLOCAL + ' - ' + (r.DESCRLOCAL || '')) + '"><span class="cd">' + esc(r.CODLOCAL) + '</span> ' + esc(r.DESCRLOCAL || '') + '</td>'
      + (state.emp ? '' : '<td class="n">' + esc(r.CODEMP) + '</td>')
      + '<td class="n vq">' + fmtQ.format(r._q) + '</td>'
      + '<td class="n">' + fmtCu.format(r._c) + '</td>'
      + '<td class="n">' + rs(r._v) + '</td>'
      + '<td class="n">' + fmtP.format(r._p) + '%</td>'
      + '<td class="n"' + (r._ni ? ' title="' + r._nic + ' com contagem, ' + (r._ni - r._nic) + ' só na cópia"' : '') + '>' + (state.invItem === null ? '<span class="nil">?</span>' : r._ni ? fmtI.format(r._ni) : '<span class="nil">0</span>') + '</td>'
      + '<td class="n">' + (!state.tops.length ? '<span class="nil">' + TRACO + '</span>' : r._na ? fmtI.format(r._na) : '<span class="nil">0</span>') + '</td>'
      + '<td>' + ult + '</td></tr>';
  }
  var pintando = false;
  function pintar(){
    var tb = $('tb'); if(!tb) return;
    var wrap = $('wrap'), v = state.view, H = CFG.ROWH, ncol = colunas().length;
    var ini = Math.max(0, Math.floor(wrap.scrollTop / H) - 15);
    var fim = Math.min(v.length, ini + Math.ceil(wrap.clientHeight / H) + 30);
    var sp = function(px){ return px > 0 ? '<tr class="sp" style="height:' + px + 'px"><td colspan="' + ncol + '"></td></tr>' : ''; };
    var h = sp(ini * H);
    for(var i = ini; i < fim; i++) h += linhaHtml(v[i]);
    tb.innerHTML = h + sp((v.length - fim) * H);
  }

  function renderTudo(){
    var aj = agrAjustes(), inv = agrInventarios();
    renderKpis(aj, inv);
    renderAjustes(aj);
    renderInventarios(inv);
    renderAbc();
    renderTabela();
    var nomeEmp = state.emp ? 'Empresa ' + state.emp : 'Todas as empresas';
    $('sub').textContent = nomeEmp + ' ' + MEIO + ' ajustes de ' + mesLbl(state.de) + ' a ' + mesLbl(state.ate);
  }
  function rodape(){
    $('footInfo').textContent = 'Custo: TGFCUS.' + META.colCusto + ' ' + MEIO + ' Inventário = CODEMP + DTCONTAGEM (TGFCTE)'
      + (META.contfinal ? ' ' + MEIO + ' concluído = AD_CONTFINAL S' : ' ' + MEIO + ' sem AD_CONTFINAL: concluído = com contagem')
      + (META.dtcopia ? ' ' + MEIO + ' duração por DTCOPIA' : '')
      + ' ' + MEIO + ' TOPs de ajuste (' + CFG.PREF_TOPS + '): ' + (state.tops.length ? state.tops.join(', ') : 'nenhuma')
      + (DEMO ? ' ' + MEIO + ' DEMONSTRAÇÃO' : '');
  }

  /* =========================================================================
     EXPORTAR (CSV ; PARA EXCEL)
     ========================================================================= */
  function exportar(){
    var lista = state.view;
    if(!lista.length){ toast('Nada para exportar.'); return; }
    var dec = function(v){ return String(Math.round(v * 1e6) / 1e6).replace('.', ','); };
    var cel = function(v){ v = vazio(v) ? '' : String(v); return /[;"\n]/.test(v) ? '"' + v.replace(/"/g, '""') + '"' : v; };
    var linhas = [['CLASSE_ABC', 'CODEMP', 'CODPROD', 'DESCRICAO', 'UNIDADE', 'GRUPO', 'CONTROLE', 'CODLOCAL', 'LOCAL', 'QTD_ATUAL', 'CUSTO_MED_SICMS', 'VALOR_TOTAL', 'PERC_ACUMULADO', 'QTD_INVENTARIOS_PERIODO', 'QTD_AJUSTES_PERIODO', 'ULTIMO_AJUSTE', 'SENTIDO', 'QTD_ULTIMO_AJUSTE'].join(';')];
    lista.forEach(function(r){
      linhas.push([r._cv, r.CODEMP, r.CODPROD, r.DESCRPROD, r.CODVOL, r.DESCRGRUPOPROD, r._ctl, r.CODLOCAL, r.DESCRLOCAL].map(cel)
        .concat([dec(r._q), dec(r._c), dec(r._v), dec(r._p), String(r._ni || 0), String(r._na || 0), dBr(r._ud), r._ud ? (r._us > 0 ? '+' : '-') : '', r._ud ? dec(Math.abs(r._uq)) : '']).join(';'));
    });
    var blob = new Blob([String.fromCharCode(0xFEFF) + linhas.join('\r\n')], {type: 'text/csv;charset=utf-8'});
    var a = document.createElement('a');
    a.href = URL.createObjectURL(blob);
    a.download = 'posicao_estoque_abc' + (state.emp ? '_emp' + state.emp : '') + '_' + mesAtual.replace('-', '') + '.csv';
    document.body.appendChild(a); a.click();
    setTimeout(function(){ URL.revokeObjectURL(a.href); a.remove(); }, 1000);
    toast(fmtI.format(lista.length) + ' posições exportadas.');
  }

  /* =========================================================================
     EVENTOS
     ========================================================================= */
  function lerFiltros(){
    state.emp = $('fEmp').value; state.loc = $('fLoc').value; state.grp = $('fGrp').value;
    var de = $('fDe').value || state.de, ate = $('fAte').value || state.ate;
    if(de > ate){ var t = de; de = ate; ate = t; }
    if(meses(de, ate).length > 36){ de = mesAdd(ate, -35); toast('Período limitado a 36 meses.'); }
    state.de = de; state.ate = ate; $('fDe').value = de; $('fAte').value = ate;
  }
  ['fEmp', 'fLoc', 'fGrp', 'fDe', 'fAte'].forEach(function(id){ $(id).addEventListener('change', function(){ lerFiltros(); carregarDados(); }); });
  $('btnAtu').addEventListener('click', function(){ state.posKey = ''; carregarDados(); });
  $('btnExp').addEventListener('click', exportar);
  $('segMet').addEventListener('click', function(e){
    var b = e.target.closest('button[data-m]'); if(!b) return;
    state.metrica = b.getAttribute('data-m');
    [].forEach.call(this.querySelectorAll('button'), function(x){ x.setAttribute('aria-pressed', String(x === b)); });
    renderAjustes(agrAjustes());
  });
  $('abc').addEventListener('click', function(e){
    var b = e.target.closest('.abcr'); if(!b) return;
    var c = b.getAttribute('data-c'); state.abc = state.abc === c ? '' : c;
    renderAbc(); renderTabela();
  });
  $('chipAbc').addEventListener('click', function(e){ if(e.target.id === 'limpaAbc'){ state.abc = ''; renderAbc(); renderTabela(); } });
  var tBusca;
  $('q').addEventListener('input', function(){
    var v = this.value;
    clearTimeout(tBusca); tBusca = setTimeout(function(){ state.q = norm(v.trim()); renderTabela(); }, 150);
  });
  $('tbl').addEventListener('click', function(e){
    var th = e.target.closest('th[data-s]'); if(!th) return;
    var k = th.getAttribute('data-s');
    state.sort = state.sort.k === k ? {k:k, dir:-state.sort.dir} : {k:k, dir:(k === 'desc' || k === 'ctl' || k === 'loc' || k === 'cod' || k === 'emp' || k === 'abc') ? 1 : -1};
    renderTabela();
  });
  $('wrap').addEventListener('scroll', function(){
    if(pintando) return; pintando = true;
    requestAnimationFrame(function(){ pintando = false; pintar(); });
  });
  $('lnkDiag').addEventListener('click', function(){
    var txt = '';
    Object.keys(RET).forEach(function(n){
      var i = RET[n], bruto = '';
      try{ bruto = JSON.stringify(i.bruto, null, 1); }catch(e){ bruto = String(i.bruto); }
      txt += '===== ' + n + ' =====\nfonte: ' + (i.fonte || '-') + '\nerro: ' + (i.erro || '-') + '\nSQL:\n' + i.sql + '\nretorno:\n' + String(bruto).substring(0, 4000) + '\n\n';
    });
    $('diagTxt').value = txt || 'Nenhuma consulta executada ainda.';
    $('ov').classList.add('open');
  });
  $('diagFechar').addEventListener('click', function(){ $('ov').classList.remove('open'); });
  document.addEventListener('keydown', function(e){ if(e.key === 'Escape') $('ov').classList.remove('open'); });
  var tRes, larg = window.innerWidth;
  window.addEventListener('resize', function(){
    clearTimeout(tRes);
    tRes = setTimeout(function(){ if(window.innerWidth === larg) return; larg = window.innerWidth; renderAjustes(agrAjustes()); renderInventarios(agrInventarios()); pintar(); }, 150);
  });

  /* ESCONDE A MOLDURA NATIVA DO GADGET (MESMA SOLUCAO DOS OUTROS PAINEIS) */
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
  var Mock = (function(){
    var seed = 7;
    function rnd(){ seed = (seed * 9301 + 49297) % 233280; return seed / 233280; }
    var emps = [{CODEMP:'1', NOMEFANTASIA:'AGRISAN MATRIZ'}, {CODEMP:'2', NOMEFANTASIA:'AGRISAN FILIAL'}];
    var locs = [{CODLOCAL:'101', DESCRLOCAL:'DEPOSITO CENTRAL'}, {CODLOCAL:'102', DESCRLOCAL:'ARMAZEM 2'}, {CODLOCAL:'201', DESCRLOCAL:'LOJA'}];
    var grus = [{CODGRUPOPROD:'10000', DESCRGRUPOPROD:'FERTILIZANTES'}, {CODGRUPOPROD:'20000', DESCRGRUPOPROD:'DEFENSIVOS'}, {CODGRUPOPROD:'30000', DESCRGRUPOPROD:'SEMENTES'}];
    var nomes = ['ADUBO NPK 04-14-08 50KG', 'UREIA AGRICOLA 50KG', 'GLIFOSATO 480 SL 20L', 'SEMENTE MILHO HIBRIDO 60M', 'CALCARIO DOLOMITICO TON',
      'FUNGICIDA AZOXISTROBINA 5L', 'INSETICIDA LAMBDA 1L', 'OLEO MINERAL 5L', 'SEMENTE SOJA 40KG', 'SULFATO DE AMONIO 50KG', 'ESPALHANTE ADESIVO 1L', 'HERBICIDA 2,4-D 20L'];
    var base = [];
    for(var i = 0; i < 260; i++){
      var g = grus[i % 3], custo = Math.round(Math.exp(1 + rnd() * 5.2) * 100) / 100, nl = 1 + Math.floor(rnd() * 3);
      for(var j = 0; j < nl; j++){
        var l = locs[(i + j) % 3];
        base.push({CODEMP: rnd() < 0.7 ? '1' : '2', CODLOCAL:l.CODLOCAL, DESCRLOCAL:l.DESCRLOCAL, CODPROD:String(1000 + i),
          DESCRPROD:nomes[i % nomes.length] + (i >= nomes.length ? ' L' + Math.floor(i / nomes.length) : ''), CODVOL: i % 4 === 0 ? 'L' : 'UN',
          DESCRGRUPOPROD:g.DESCRGRUPOPROD, CODGRUPOPROD:g.CODGRUPOPROD, CONTROLE: i % 5 === 0 ? 'LT' + (2600 + i + j) : ' ',
          QTD: Math.round(Math.pow(rnd(), 2.2) * 900 + 1), CUSTO: custo});
      }
    }
    function posicao(ctx){
      var rows = base.filter(function(r){ return !ctx.emp || r.CODEMP === ctx.emp; }).map(function(r){ var o = {}; for(var k in r) o[k] = r[k]; o.VALOR = o.QTD * o.CUSTO; return o; });
      var pv = {}, tot = 0;
      rows.forEach(function(r){ pv[r.CODPROD] = (pv[r.CODPROD] || 0) + r.VALOR; tot += r.VALOR; });
      var prods = Object.keys(pv).sort(function(a, b){ return pv[b] - pv[a] || a - b; }), acum = 0, perc = {}, rk = {};
      prods.forEach(function(p, i){ acum += pv[p]; perc[p] = acum / tot * 100; rk[p] = i + 1; });
      rows.forEach(function(r){
        r.VLRPROD = pv[r.CODPROD]; r.PERC = perc[r.CODPROD]; r.VLRGERAL = tot; r.TOTLINHAS = rows.length;
        r.CURVA = rk[r.CODPROD] === 1 || r.PERC <= 60 ? 'A' : r.PERC <= 80 ? 'B' : 'C';
      });
      rows.sort(function(a, b){ return b.QTD - a.QTD || a.CODPROD - b.CODPROD; });
      return rows;
    }
    function inventarios(ctx){
      var out = [], s0 = seed; seed = 11;
      var ini = ctx.p.pIni, fim = ctx.p.fim, m = ini.substring(0, 4) + '-' + ini.substring(4, 6), mf = fim.substring(0, 4) + '-' + fim.substring(4, 6);
      while(m < mf){
        emps.forEach(function(e){
          if(ctx.emp && ctx.emp !== e.CODEMP) return;
          var n = rnd() < 0.55 ? 1 : rnd() < 0.3 ? 2 : 0;
          for(var k = 0; k < n; k++){
            var dia = 3 + Math.floor(rnd() * 24), d = m.replace('-', '') + pad(dia), dc = m.replace('-', '') + pad(Math.max(1, dia - Math.floor(rnd() * 5)));
            var ni = 60 + Math.floor(rnd() * 220), ok = rnd() < 0.8;
            out.push({CODEMP:e.CODEMP, NOMEFANTASIA:e.NOMEFANTASIA, DTCONT:d, DTCOPIA:dc, CONCL: ok ? '1' : '0', QTDCONT:'2', QTDPROD:'120',
              QTDITENS:String(ni), QTDCONTADOS:String(Math.round(ni * (ok ? 0.85 + rnd() * 0.15 : 0.2 + rnd() * 0.4)))});
          }
        });
        m = mesAdd(m, 1);
      }
      seed = s0;
      return out.sort(function(a, b){ return a.DTCONT < b.DTCONT ? -1 : 1; });
    }
    function ajustes(ctx){
      var out = [];
      ctx.p.meses.forEach(function(m, i){
        var f = ctx.emp === '2' ? 0.4 : 1, t = 0.6 + Math.sin(i / 2) * 0.4;
        out.push({MES:m, SENT:'1', DOCS:String(1 + (i % 3)), ITENS:String(Math.round((8 + rnd() * 30) * f)), QTD:String(Math.round((40 + rnd() * 300) * f)), VLR:String(Math.round((1500 + rnd() * 9000 * t) * f))});
        out.push({MES:m, SENT:'-1', DOCS:String(1 + (i % 2)), ITENS:String(Math.round((10 + rnd() * 40) * f)), QTD:String(-Math.round((60 + rnd() * 380) * f)), VLR:String(-Math.round((2500 + rnd() * 14000 * t) * f))});
      });
      return out;
    }
    function ultAjuste(ctx){
      var fim = ctx.p.fim, ini = ctx.p.ini, out = [];
      base.forEach(function(r, i){
        if(i % 4) return;
        var mi = Math.floor(rnd() * ctx.p.meses.length), m = ctx.p.meses[mi];
        out.push({CODEMP:r.CODEMP, CODLOCAL:r.CODLOCAL, CODPROD:r.CODPROD, CONTROLE:r.CONTROLE, DTK:m.replace('-', '') + pad(1 + Math.floor(rnd() * 27)),
          SENT: rnd() < 0.45 ? '1' : '-1', QTD: String(1 + Math.floor(rnd() * 20)), QTDAJ: String(1 + Math.floor(rnd() * 3))});
      });
      return out.filter(function(u){ return u.DTK >= ini && u.DTK < fim; });
    }
    return {query: function(nome, ctx){
      var a;
      switch(nome){
        case 'colunas': a = [{TABLE_NAME:'TGFCTE', COLUMN_NAME:'DTCOPIA'}, {TABLE_NAME:'TGFCTE', COLUMN_NAME:'AD_CONTFINAL'}, {TABLE_NAME:'TGFCUS', COLUMN_NAME:'CUSSEMICM'}]; break;
        case 'empresas': a = emps.slice(); break;
        case 'locais': a = locs.slice(); break;
        case 'grupos': a = grus.slice(); break;
        case 'prefTops': a = [{TEXTO:'18,19,48,49,52,132'}]; break;
        case 'invItem':
          a = base.filter(function(r, i){ return i % 3 !== 2 && (!ctx.emp || r.CODEMP === ctx.emp); }).map(function(r, i){
            var n = 1 + (i % 3); return {CODEMP:r.CODEMP, CODLOCAL:r.CODLOCAL, CODPROD:r.CODPROD, CONTROLE:r.CONTROLE, QTDINV:String(n), QTDINVCONT:String(n - (i % 5 === 0 ? 1 : 0))};
          }); break;
        case 'posicao': a = posicao(ctx); break;
        case 'inventarios': a = inventarios(ctx); break;
        case 'acuracidade': a = [{ITENS: ctx.emp === '2' ? '612' : '1845', OK: ctx.emp === '2' ? '559' : '1611'}]; break;
        case 'ajustes': a = ajustes(ctx); break;
        case 'ultAjuste': a = ultAjuste(ctx); break;
        default: a = [];
      }
      a.reconhecido = true;
      return a;
    }};
  })();

  /* INICIO */
  $('fDe').value = state.de; $('fAte').value = state.ate;
  esconderMolduraSankhya();
  if(DEMO) toast('Demonstração: aberto fora do Sankhya, usando dados fictícios.');
  carregarMeta();
})();
</script>
</body>
</html>
