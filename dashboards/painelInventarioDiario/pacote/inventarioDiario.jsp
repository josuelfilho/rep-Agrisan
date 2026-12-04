<%@ page language="java" contentType="text/html; charset=ISO-8859-1" pageEncoding="UTF-8" isELIgnored ="false"%>
<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">
<%@ page import="java.util.*" %>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<html>
<head>
	<title>Inventário Diário - Contagem de Estoque</title>
	<meta http-equiv="X-UA-Compatible" content="IE=edge">
	<style type="text/css">
/* AGRISAN - DASH HTML5 "INVENTARIO DIARIO" (mesmo padrao visual do dash Inventario Horos - Contagem de Estoque) */
:root {
	--fundo: #f3f4f2;
	--superficie: #ffffff;
	--borda: #dcdcd6;
	--grade: #ecece7;
	--tinta: #1d1d1b;
	--tinta2: #52514e;
	--muted: #8a8882;
	--accent: #3a9b43;      /* verde Sankhya */
	--accent-esc: #2e7d36;
	--accent-claro: #e6f3e7;
	--neg: #c62828;
	--pos: #2e7d36;
	--pend: #fff6d6;        /* quantidade digitada e ainda nao gravada */
	--pend-borda: #e0b94a;
}
* { box-sizing: border-box; }
html, body { margin: 0; padding: 0; height: 100%; }
body {
	background: var(--fundo); color: var(--tinta);
	font: 12px/1.35 system-ui, -apple-system, "Segoe UI", Arial, sans-serif;
	overflow: hidden;
}
#app { display: flex; flex-direction: column; height: 100vh; padding: 6px 8px 8px; gap: 6px; }

/* cabecalho (padding a direita: botao de menu que o Sankhya sobrepoe no componente) */
.topo { position: relative; z-index: 20; background: var(--superficie); border: 1px solid var(--borda); border-radius: 6px;
	padding: 6px 60px 7px 12px; }
.sem-moldura .topo { padding-right: 12px; }
.topo-linha { display: flex; flex-wrap: wrap; align-items: flex-end; gap: 6px 16px; }
.topo-linha { align-items: flex-end; }
/* botao de ajuda (?) no fim do cabecalho */
.btn-ajuda { width: 30px; height: 30px; flex: 0 0 30px; border-radius: 50%; border: 1px solid #9fcca4; background: #eef7ef; color: var(--accent-esc);
	font: 700 15px/1 system-ui, -apple-system, "Segoe UI", Arial, sans-serif; cursor: pointer; align-self: center; }
.btn-ajuda:hover { background: var(--accent); border-color: var(--accent); color: #fff; }
/* janela de ajuda */
.ajuda { display: flex; flex-direction: column; gap: 10px; }
.ajuda-item { display: grid; grid-template-columns: 210px 1fr; gap: 12px; align-items: start; padding-bottom: 10px; border-bottom: 1px solid var(--grade); }
.ajuda-item:last-child { border-bottom: 0; padding-bottom: 0; }
.ajuda-item .btn { pointer-events: none; justify-content: flex-start; width: 100%; }
.ajuda-item p { margin: 0 0 3px; }
.ajuda-item ul { margin: 2px 0 0; padding-left: 18px; color: var(--tinta2); font-size: 12px; }
.ajuda-botoes { font-size: 12px; background: #fafaf8; border: 1px solid var(--grade); border-radius: 6px; padding: 8px 12px; }
.ajuda-botoes table { border-collapse: collapse; margin-top: 4px; }
.ajuda-botoes td { padding: 2px 14px 2px 0; }
.ajuda-botoes .ok { color: var(--pos); font-weight: 700; }
.ajuda-botoes .falta { color: var(--neg); font-weight: 700; }
.ajuda-fluxo { background: #f6fbf6; border: 1px solid #cfe5d1; border-radius: 6px; padding: 8px 12px; font-size: 12px; }
.filtros { display: flex; flex-wrap: wrap; align-items: flex-end; gap: 6px 10px; }
.campo { display: flex; flex-direction: column; font-size: 10.5px; color: var(--tinta2); gap: 1px; position: relative; }
.campo .obg { color: var(--neg); }
select, input[type=text] { font: inherit; color: var(--tinta); border: 1px solid var(--borda); border-radius: 4px; padding: 3px 7px;
	background: #fff; height: 26px; }
select { min-width: 150px; padding-right: 2px; }
input[type=text] { width: 100%; }
select:focus, input[type=text]:focus { outline: none; border-color: var(--accent); box-shadow: 0 0 0 2px rgba(58, 155, 67, .18); }
input.erro { border-color: var(--neg) !important; box-shadow: 0 0 0 2px rgba(198, 40, 40, .15) !important; }
.btn { font: inherit; height: 26px; padding: 0 12px; border: 1px solid var(--borda); background: #f7f7f5; color: var(--tinta);
	border-radius: 4px; cursor: pointer; white-space: nowrap; }
.btn:hover { background: #eeeeea; }
.btn:disabled { opacity: .55; cursor: default; }
.btn:disabled:hover { background: #f7f7f5; }
.btn.prim { background: var(--accent); border-color: var(--accent); color: #fff; font-weight: 600; }
.btn.prim:hover { background: var(--accent-esc); border-color: var(--accent-esc); }
.btn.prim:disabled:hover { background: var(--accent); }
.btn.perigo { background: var(--neg); border-color: var(--neg); color: #fff; font-weight: 600; }
.btn .qtd { display: inline-block; background: #fff; color: var(--accent-esc); font-size: 10px; font-weight: 700; border-radius: 8px;
	padding: 0 6px; line-height: 15px; margin-left: 5px; }
.btn { display: inline-flex; align-items: center; gap: 6px; }
.btn .ic { width: 14px; height: 14px; fill: currentColor; flex: 0 0 auto; }

/* botoes de acao da contagem: cor por tipo de acao, com icone */
.btn.ac { height: 32px; padding: 0 14px; border-radius: 6px; font-weight: 600; font-size: 12.5px; box-shadow: 0 1px 2px rgba(0, 0, 0, .06);
	transition: background .12s, border-color .12s, box-shadow .12s; }
.btn.ac:not(:disabled):hover { box-shadow: 0 2px 6px rgba(0, 0, 0, .12); }
.btn.ac .qtd { background: #24502a; color: #fff; }
.btn.verde { background: #eef7ef; border-color: #9fcca4; color: #24502a; }
.btn.verde:not(:disabled):hover { background: #e0f0e2; border-color: #7dbb84; }
.btn.vermelho { background: #fdf0ef; border-color: #f0b9b3; color: #a3261f; }
.btn.vermelho:not(:disabled):hover { background: #fbe1de; border-color: #e59990; }
.btn.vermelho .qtd { background: #a3261f; }
.btn.excel { background: #e9f4ee; border-color: #a6cfb6; color: #1d6f42; }
.btn.excel:not(:disabled):hover { background: #d9ede1; border-color: #84bd9b; }
.btn.escuro { background: #24502a; border-color: #24502a; color: #fff; }
.btn.escuro:not(:disabled):hover { background: #1b3d20; border-color: #1b3d20; }
.btn.ajuste { background: #1f5fa8; border-color: #1f5fa8; color: #fff; }
.btn.ajuste:not(:disabled):hover { background: #184d8a; border-color: #184d8a; }
.btn.ac:disabled { opacity: .45; box-shadow: none; }
.btn.escuro:disabled:hover { background: #24502a; }
.btn.ajuste:disabled:hover { background: #1f5fa8; }
.espaco { flex: 1; }
.sep { width: 1px; align-self: stretch; background: var(--grade); margin: 0 2px; }
.muted { color: var(--muted); }
.chk { display: inline-flex; align-items: center; gap: 4px; font-size: 11.5px; color: var(--tinta2); cursor: pointer; white-space: nowrap; }
.chk input { margin: 0; accent-color: var(--accent); }

/* faixa do inventario do dia: situacao da copia por empresa */
.dia-inv { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; background: #f6fbf6; border: 1px solid #b9d9bc; border-radius: 6px;
	padding: 4px 10px; font-size: 11.5px; color: #24502a; }
.dia-inv.alerta-dia { background: #fff8e6; border-color: #e6c16a; color: #6b4a00; }
.dia-inv.folga { background: #f4f4f1; border-color: var(--borda); color: var(--tinta2); }
.dia-inv .dia-tit { font-weight: 700; margin-right: 4px; }
.dia-inv .dia-tit small { font-weight: 400; margin-left: 6px; color: var(--tinta2); }
.dia-emp { font: inherit; font-size: 11px; border-radius: 12px; padding: 1px 10px; border: 1px solid; cursor: pointer; white-space: nowrap; }
.dia-emp.ok { background: #e6f3e7; border-color: #7dbb84; color: #1d4a22; }
.dia-emp.pend { background: #fff6d6; border-color: #e0b94a; color: #6b4a00; }
.dia-emp.falta { background: #fdecea; border-color: #f0b9b3; color: #a3261f; font-weight: 600; }
.dia-emp:hover { filter: brightness(.96); }
/* agenda anual */
.ag-topo { display: flex; align-items: flex-end; gap: 8px; margin-bottom: 6px; }
.ag-ano { font-size: 15px; min-width: 48px; text-align: center; }
.ag-leg { display: flex; gap: 10px; align-items: center; font-size: 11px; margin-bottom: 6px; }
.ag-leg span:not(.muted) { padding: 0 6px; border-radius: 3px; border: 1px solid var(--borda); }
.ag-leg .fer, .ag-dias button.fer { background: #fdecea; border-color: #e59990; color: #a3261f; font-weight: 700; }
.ag-leg .folga, .ag-dias button.folga { background: #f0f0ec; color: #a5a39c; }
.ag-leg .hoje { box-shadow: inset 0 0 0 2px var(--accent); }
.ag-grade { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px 12px; }
.ag-nome { font-weight: 700; font-size: 11.5px; color: var(--accent-esc); }
.ag-sem, .ag-dias { display: grid; grid-template-columns: repeat(7, 1fr); gap: 1px; }
.ag-sem { font-size: 9.5px; color: var(--muted); text-align: center; }
.ag-dias button { font: inherit; font-size: 10.5px; height: 19px; padding: 0; border: 1px solid transparent; border-radius: 3px; background: #fff; cursor: pointer;
	font-variant-numeric: tabular-nums; }
.ag-dias button:hover { border-color: var(--accent); }
.ag-dias button.hoje { box-shadow: inset 0 0 0 2px var(--accent); }

.aviso { background: #fdecea; border: 1px solid #f2c0bb; color: #8e1c16; border-radius: 6px; padding: 6px 12px; font-size: 12px; }
.aviso.info { background: #eef6ef; border-color: #b9d9bc; color: #24502a; }

/* painel da contagem */
.painel { background: var(--superficie); border: 1px solid var(--borda); border-radius: 6px; position: relative; }
.painel-grid { flex: 1 1 0; min-height: 300px; display: flex; flex-direction: column; overflow: hidden;
	border: 1px solid #9fcca4; border-top: 4px solid var(--accent); box-shadow: 0 4px 14px rgba(46, 125, 54, .16); }
.painel-topo { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
.grid-topo { padding: 7px 12px; border-bottom: 1px solid #cfe5d1; background: #f8fbf8; }
.grid-topo input[type=text] { width: 270px; }
/* painel de confronto (coluna Diferenca = segunda base menos a primeira) */
.confronto { display: inline-flex; align-items: center; gap: 6px; background: #fff; border: 1px solid #b9d9bc; border-radius: 6px; padding: 3px 4px 3px 10px; }
.confronto .conf-rot { font-size: 11px; font-weight: 700; color: var(--accent-esc); text-transform: uppercase; letter-spacing: .3px; }
.confronto .conf-x { font-weight: 700; color: var(--tinta2); }
.confronto select { min-width: 130px; height: 26px; border-color: #cfe5d1; }
.painel-sub { font-size: 11px; color: var(--muted); }
.segs { display: inline-flex; border: 1px solid var(--borda); border-radius: 4px; overflow: hidden; }
.segs button { font: inherit; height: 26px; padding: 0 12px; border: 0; border-right: 1px solid var(--borda); background: #fff; color: var(--tinta2); cursor: pointer; }
.segs button:last-child { border-right: 0; }
.segs button:hover { background: #f4f4f1; }
.segs button.on { background: var(--accent); color: #fff; font-weight: 700; }
.segs button.nova { font-style: italic; }
.barra { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; padding: 6px 12px; border-bottom: 1px solid var(--grade); }

/* grade */
.grid-scroll { flex: 1 1 auto; overflow: auto; position: relative; }
.grid { border-collapse: separate; border-spacing: 0; width: 100%; font-size: 13px; font-variant-numeric: tabular-nums; }
.grid th { position: sticky; top: 0; z-index: 2; background: #eef6ef; color: #24502a; font-weight: 700; text-align: left;
	padding: 7px 8px; border-bottom: 2px solid #b9d9bc; white-space: nowrap; user-select: none; }
.grid th.n, .grid td.n { text-align: right; }
.grid th.cont { cursor: pointer; }
.grid th.cont:hover { background: #e3f0e4; }
.grid th.ativa { background: var(--accent); color: #fff; border-bottom-color: var(--accent-esc); }
/* contagem final (AD_CONTFINAL = 'S'): somente consulta */
.grid th.final { background: #24502a; color: #fff; border-bottom-color: #173a1c; }
.grid td.final { background: #f1f8f1; font-weight: 600; }
.segs button.final { font-weight: 700; }
.selo-final { display: inline-block; background: #24502a; color: #fff; font-weight: 700; border-radius: 3px; padding: 1px 7px; margin-right: 6px; }
.grid th.sel, .grid td.sel { width: 30px; text-align: center; padding-left: 4px; padding-right: 4px; }
.grid th.sel input, .grid td.sel input { margin: 0; accent-color: var(--accent); cursor: pointer; }
.grid td { padding: 3px 8px; border-bottom: 1px solid var(--grade); white-space: nowrap; height: 30px; }
.grid td.desc { white-space: normal; min-width: 220px; max-width: 420px; }
.grid td.ref { font-size: 12px; color: var(--tinta2); white-space: nowrap; }
/* controle (lote) editavel nos itens com contagem */
.grid td.ctl { padding: 2px 4px; }
.grid input.cl { width: 130px; height: 26px; font: inherit; font-size: 12.5px; border: 1px solid var(--borda); border-radius: 4px; padding: 2px 6px; background: #fff; }
.grid input.cl:focus { outline: none; border-color: var(--accent); box-shadow: 0 0 0 2px rgba(58, 155, 67, .25); }
.grid input.cl::placeholder { color: #c4c3bd; font-style: italic; }
.grid input.cl.pend { background: var(--pend); border-color: var(--pend-borda); }
.grid td.local { white-space: normal; min-width: 110px; max-width: 200px; font-size: 12px; color: var(--tinta2); }
.grid td.local .cod { color: var(--tinta); font-weight: 600; font-variant-numeric: tabular-nums; }
.grid td.grupo { white-space: normal; min-width: 110px; max-width: 200px; font-size: 12px; color: var(--tinta2); }
/* bases do confronto: contorno nas colunas comparadas */
.grid th.conf { box-shadow: inset 0 -3px 0 #d99a14; }
.grid td.conf { box-shadow: inset 2px 0 0 rgba(217, 154, 20, .35), inset -2px 0 0 rgba(217, 154, 20, .35); }
.grid th.dif-th small { display: block; font-size: 10px; font-weight: 600; opacity: .8; }
.grid tbody tr:hover td { background: #fafbf8; }
.grid tbody tr.marcada td { background: #f1f8f1; }
.grid td.ativa { background: #f6fbf6; padding: 2px 4px; }
.grid tbody tr:hover td.ativa { background: #eef7ef; }
.grid td .herdada { color: var(--muted); font-style: italic; }
.grid td .nc { color: #c4c3bd; }
.grid td.dif.neg { color: var(--neg); font-weight: 600; }
.grid td.dif.pos { color: var(--pos); font-weight: 600; }
.grid input.q { width: 110px; height: 26px; text-align: right; font: inherit; font-variant-numeric: tabular-nums; border: 1px solid var(--borda);
	border-radius: 4px; padding: 2px 6px; background: #fff; }
.grid input.q:focus { outline: none; border-color: var(--accent); box-shadow: 0 0 0 2px rgba(58, 155, 67, .25); }
.grid input.q::placeholder { color: #b0afa9; font-style: italic; }
.grid input.q.pend { background: var(--pend); border-color: var(--pend-borda); }
.grid .tag { display: inline-block; font-size: 10px; font-weight: 700; border-radius: 3px; padding: 0 4px; margin-left: 4px; vertical-align: 1px; }
.grid .tag.novo { background: #e7effb; color: #2a5ea8; }
.vazio { padding: 40px 20px; text-align: center; color: var(--muted); font-size: 13px; }
.rodape { padding: 5px 12px; border-top: 1px solid var(--grade); font-size: 11px; color: var(--tinta2); display: flex; gap: 18px; flex-wrap: wrap; }
.rodape b { font-variant-numeric: tabular-nums; }
/* totais (itens exibidos): estoque atual, copia e cada contagem, alinhados a direita */
.rodape .totais { margin-left: auto; display: inline-flex; flex-wrap: wrap; gap: 4px 6px; align-items: center; }
.rodape .tot { display: inline-flex; align-items: baseline; gap: 5px; background: #f6fbf6; border: 1px solid #cfe5d1; border-radius: 4px;
	padding: 1px 8px; white-space: nowrap; }
.rodape .tot b { color: var(--tinta); font-size: 11.5px; }
.rodape .tot.est { background: #eef4fc; border-color: #b4cdee; }
.rodape .tot.cont { background: #fff; }
.rodape .tot.cont .ativa b { color: var(--accent-esc); text-decoration: underline; text-underline-offset: 2px; }
.rodape .tot .cs { color: var(--muted); }

.carregando { position: absolute; inset: 0; background: rgba(255, 255, 255, .7); display: none; align-items: center; justify-content: center;
	gap: 10px; z-index: 30; font-size: 13px; color: var(--tinta2); }
.ocupado .carregando { display: flex; }
.spin { width: 22px; height: 22px; border: 3px solid #cfe5d1; border-top-color: var(--accent); border-radius: 50%; animation: gira .8s linear infinite; }
@keyframes gira { to { transform: rotate(360deg); } }

/* janela */
.modal-fundo { position: fixed; inset: 0; background: rgba(20, 20, 18, .35); z-index: 100; display: flex; align-items: center; justify-content: center; }
.modal { background: #fff; border-radius: 8px; box-shadow: 0 14px 40px rgba(0, 0, 0, .25); width: 520px; max-width: calc(100vw - 30px);
	max-height: calc(100vh - 30px); display: flex; flex-direction: column; }
.modal.larga { width: 720px; }
.modal-rodape { align-items: center; }
.rod-info { font-size: 12px; color: var(--tinta2); }
/* ajuste de estoque */
.resumo-aj { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin: 10px 0; }
.resumo-aj div { border: 1px solid var(--borda); border-radius: 6px; padding: 6px 10px; display: flex; align-items: center; gap: 10px; }
.resumo-aj b { font-size: 20px; font-variant-numeric: tabular-nums; }
.resumo-aj span { font-size: 11px; color: var(--tinta2); line-height: 1.3; }
.passos { margin: 6px 0 10px; padding-left: 20px; }
.passos li { margin: 3px 0; }
.passos li.rodando { color: #1f5fa8; font-weight: 600; }
.passos li.rodando::after { content: "  executando..."; font-weight: 400; font-style: italic; }
.passos li.ok { color: var(--pos); }
.passos li.ok::after { content: "  ok"; font-weight: 700; }
.alerta { margin-top: 10px; background: #fff6d6; border: 1px solid #e0b94a; border-radius: 5px; padding: 6px 10px; font-size: 12px; }
.notas { margin-top: 8px; }
.notas > div { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 4px; }
.nota { background: #eef4fc; border: 1px solid #b4cdee; color: #1f4f8f; border-radius: 4px; padding: 1px 8px; font-weight: 600; font-variant-numeric: tabular-nums; }
.modal-topo { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; border-bottom: 1px solid var(--grade);
	font-size: 14px; font-weight: 600; }
.modal-fecha { border: 0; background: transparent; font-size: 20px; line-height: 1; cursor: pointer; color: var(--tinta2); }
.modal-corpo { padding: 12px 14px; overflow: auto; font-size: 12.5px; line-height: 1.5; }
.modal-corpo .campo { margin-bottom: 8px; font-size: 11px; }
.modal-corpo .linha2 { display: flex; gap: 10px; }
.modal-corpo .linha2 > * { flex: 1; }
.modal-rodape { display: flex; justify-content: flex-end; gap: 8px; padding: 10px 14px; border-top: 1px solid var(--grade); }
.modal-erro { color: var(--neg); margin-top: 6px; }
.lista-prod { border: 1px solid var(--borda); border-radius: 4px; max-height: 210px; overflow: auto; margin-top: 4px; }
.lista-prod div { padding: 4px 8px; cursor: pointer; border-bottom: 1px solid var(--grade); display: flex; gap: 8px; }
.lista-prod div:hover { background: #f4f7f4; }
.lista-prod div.on { background: var(--accent-claro); font-weight: 600; }
.lista-prod div .c { width: 60px; text-align: right; color: var(--tinta2); font-variant-numeric: tabular-nums; }
.lista-prod div .u { margin-left: auto; color: var(--muted); }
.lista-prod .vz { color: var(--muted); cursor: default; justify-content: center; }
.radios label { display: flex; align-items: center; gap: 6px; padding: 3px 0; cursor: pointer; }
.radios input { accent-color: var(--accent); }

/* ===== COMPACTO: fontes e alturas menores para caber mais linhas na grade ===== */
body { font-size: 11px; }
#app { padding: 4px 6px 6px; gap: 4px; }
.topo { padding-top: 4px; padding-bottom: 5px; }
select, input[type=text] { height: 24px; padding: 2px 6px; font-size: 11px; }
.campo { font-size: 10px; }
.btn { height: 24px; padding: 0 10px; font-size: 11px; }
.btn-ajuda { width: 26px; height: 26px; flex-basis: 26px; font-size: 13px; }
.grid-topo { padding: 4px 10px; gap: 8px; }
.segs button { height: 24px; padding: 0 10px; font-size: 11px; }
.confronto { padding: 2px 3px 2px 8px; }
.confronto .conf-rot { font-size: 10px; }
.confronto select { height: 22px; min-width: 120px; }
.chk { font-size: 11px; }
.grid-topo input[type=text] { width: 250px; }
.barra { padding: 4px 10px; gap: 5px; }
.btn.ac { height: 27px; padding: 0 11px; font-size: 11.5px; border-radius: 5px; }
.btn .ic { width: 13px; height: 13px; }
.grid { font-size: 11.5px; }
.grid th { padding: 4px 6px; font-size: 11px; }
.grid th.dif-th small { font-size: 9px; }
.grid td { padding: 1px 6px; height: 23px; line-height: 1.25; }
.grid td.ativa, .grid td.ctl { padding: 1px 3px; }
.grid td.desc { min-width: 200px; }
.grid td.ref, .grid td.local, .grid td.grupo { font-size: 11px; }
.grid input.q { height: 20px; width: 96px; padding: 1px 5px; font-size: 11.5px; }
.grid input.cl { height: 20px; width: 118px; padding: 1px 5px; font-size: 11px; }
.grid th.sel, .grid td.sel { width: 26px; }
.grid .tag { font-size: 9px; }
.rodape { padding: 3px 10px; font-size: 10.5px; }
.aviso { padding: 4px 10px; font-size: 11px; }
/* uma linha por item: descricao, grupo e local sem quebra (texto inteiro no tooltip) */
.grid td.desc, .grid td.grupo, .grid td.local { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.grid td.desc { max-width: 380px; }
.grid td.grupo { max-width: 170px; }
.grid td.local { max-width: 190px; }

/* ===== COLUNAS QUE CABEM NA TELA: larguras calculadas no JS (colgroup); texto cortado com "..." ===== */
.grid { table-layout: fixed; }
.grid th, .grid td { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.grid th.dif-th small { overflow: hidden; text-overflow: ellipsis; }
.grid td.desc, .grid td.grupo, .grid td.local, .grid td.ref, .grid td.tipo { max-width: none; min-width: 0; }
.grid input.q, .grid input.cl { width: 100%; }
/* tipo de estoque (como no Ajuste nativo) */
.grid td.tipo { font-size: 11px; color: var(--tinta2); }
.grid .tp { display: inline-block; font-size: 10px; font-weight: 700; border-radius: 3px; padding: 0 5px; line-height: 15px; }
.grid .tp.pr { background: #eef1ee; color: #52514e; }
.grid .tp.pt { background: #fff1db; color: #8a5a00; }
.grid .tp.tc { background: #e7effb; color: #2a5ea8; }
.grid .tp.cs { background: #f3e8fb; color: #6b3a99; }
.grid .parc { color: var(--tinta); }
/* titulos das contagens quebram em 2 linhas em vez de cortar (ex.: "3a contagem - FINAL") */
.grid th.cont, .grid th.dif-th { white-space: normal; line-height: 1.15; vertical-align: bottom; }
/* desfazer contagem final (ambar); nao usar ".alerta", que e a caixa de aviso das janelas */
.btn.ambar { background: #fff6e0; border-color: #e6c16a; color: #7a5200; }
.btn.ambar:not(:disabled):hover { background: #ffedc2; border-color: #d9a93a; }
/* contagem aberta pelo "+ Contagens" e ainda sem quantidade gravada */
.grid th .th-nova { font-weight: 400; font-style: italic; font-size: 10px; opacity: .85; }
/* retorno do ajuste: notas geradas com link para a central */
.aj-ok { background: #eef6ef; border: 1px solid #b9d9bc; color: #24502a; border-radius: 6px; padding: 6px 10px; }
.notas-tit { display: flex; align-items: baseline; gap: 10px; margin: 12px 0 4px; padding-left: 8px; border-left: 4px solid var(--borda); }
.notas-tit.entrada { border-left-color: var(--pos); }
.notas-tit.saida { border-left-color: var(--neg); }
.tab-notas { width: 100%; border-collapse: collapse; font-size: 12px; font-variant-numeric: tabular-nums; table-layout: fixed; }
.tab-notas th { text-align: left; background: #f4f6f4; color: var(--tinta2); font-weight: 600; padding: 4px 6px; border-bottom: 1px solid var(--borda); }
.tab-notas td { padding: 4px 6px; border-bottom: 1px solid var(--grade); white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.tab-notas th.n, .tab-notas td.n { text-align: right; }
.tab-notas th:nth-child(1) { width: 92px; } .tab-notas th:nth-child(2) { width: 72px; } .tab-notas th:nth-child(4) { width: 84px; }
.tab-notas th:nth-child(5) { width: 48px; } .tab-notas th:nth-child(6) { width: 108px; } .tab-notas th:nth-child(7) { width: 104px; }
.link-nota { display: inline-block; background: #eef4fc; border: 1px solid #b4cdee; color: #1f4f8f; border-radius: 4px; padding: 0 8px;
	font-weight: 700; text-decoration: none; }
.link-nota:hover { background: #1f5fa8; border-color: #1f5fa8; color: #fff; }
</style>
	<snk:load/> <!-- essa tag deve ficar nesta posição -->
</head>
<body>

	<%-- ==========================================================================
	     AGRISAN - INVENTÁRIO DIÁRIO: LANÇAMENTO E CONFERÊNCIA DE CONTAGEM (HTML5)
	     Baseado no dash "Inventário Horos - Contagem de Estoque", sem as fichas de contagem e com totais no rodapé.
	     Leitura: executeQuery (TGFCTE: cópia = SEQUENCIA 1, contagem N = SEQUENCIA N + 1).
	     Gravação: botões de ação Java da instância ContagemEstoque (ActionButtonsSP.executeJava).
	     Ajuste: serviços nativos AjusteEstoqueSP.gerarZero / ajustarEstoque (mgeinvent).
	     ========================================================================== --%>

	<div id="prm" style="display:none" data-sessao="<c:out value='${pageContext.session.id}'/>"></div>

	<div id="app">
		<!-- INVENTÁRIO (empresa / cópia / data da contagem) -->
		<div class="topo">
			<div class="topo-linha">
				<div class="filtros">
					<label class="campo"><span>Empresa <span class="obg">*</span></span>
						<select id="selEmp"></select>
					</label>
					<label class="campo"><span>Cópia de estoque <span class="obg">*</span></span>
						<select id="selCopia"></select>
					</label>
					<label class="campo" title="Data em que as contagens são gravadas (normalmente a mesma da cópia)"><span>Data da contagem</span>
						<select id="selDtCont"></select>
					</label>
					<button type="button" id="btnAbrir" class="btn prim" title="Carrega a cópia e as contagens">Abrir</button>
				</div>
				<span class="espaco"></span>
				<button type="button" id="btnAgenda" class="btn" title="Agenda do inventário diário: dias de trabalho (seg-sex / seg-sáb) e feriados">Agenda</button>
				<button type="button" id="btnAjuda" class="btn-ajuda" title="Ajuda: o que cada botão da tela faz">?</button>
			</div>
		</div>

		<!-- INVENTÁRIO DO DIA: cópia esperada pela agenda e situação de cada empresa da preferência AD_INVDIAEMP -->
		<div id="diaInv" class="dia-inv" style="display:none"></div>

		<div id="aviso" class="aviso" style="display:none"></div>

		<!-- CONTAGENS -->
		<div class="painel painel-grid">
			<div class="painel-topo grid-topo">
				<div class="segs" id="segCont" title="Contagem em digitação (a coluna editável)"></div>
				<button type="button" id="btnNova" class="btn" title="Abre contagens novas (quantas quiser) ou remove as abertas que ficaram vazias">+ Contagens</button>
				<div class="painel-sub" id="gridSub"></div>
				<span class="espaco"></span>
				<div class="confronto" id="confPainel" title="Bases comparadas na coluna Diferença (a segunda menos a primeira)">
					<span class="conf-rot">Confronto</span>
					<select id="confA"></select>
					<span class="conf-x">x</span>
					<select id="confB"></select>
				</div>
				<label class="chk" title="Mostra só os itens com diferença no confronto escolhido"><input type="checkbox" id="chkDiv"> Com divergências</label>
				<label class="chk" title="Mostra só os itens sem quantidade na contagem em digitação"><input type="checkbox" id="chkNaoCont"> Não contados</label>
				<input type="text" id="txtBusca" placeholder="Pesquisar código, produto, grupo, local ou controle" autocomplete="off">
			</div>
			<div class="barra">
				<button type="button" id="btnSalvar" class="btn prim" disabled title="Grava as quantidades digitadas (Ctrl+S)">Salvar</button>
				<button type="button" id="btnDesfazer" class="btn" disabled title="Descarta as quantidades ainda não gravadas">Desfazer</button>
				<span class="sep"></span>
				<button type="button" id="btnIncluir" class="btn ac verde">Adicionar produto</button>
				<button type="button" id="btnRemover" class="btn ac vermelho" disabled title="Tira os itens marcados do inventário (cópia e contagens)">Remover do inventário</button>
				<button type="button" id="btnExcel" class="btn ac excel" title="Exporta a lista exibida para Excel (.xlsx)">Exportar Excel</button>
				<span class="espaco"></span>
				<button type="button" id="btnFinal" class="btn ac escuro">Gerar contagem final</button>
				<button type="button" id="btnDesfazerFinal" class="btn ac ambar">Desfazer contagem final</button>
				<button type="button" id="btnAjuste" class="btn ac ajuste">Gerar ajuste de estoque</button>
			</div>
			<div class="grid-scroll" id="gridScroll">
				<table class="grid" id="grid">
					<colgroup id="gridCols"></colgroup>
					<thead><tr id="gridHead"></tr></thead>
					<tbody id="gridBody"></tbody>
				</table>
				<div id="gridVazio" class="vazio">Escolha a empresa e a cópia de estoque e clique em <b>Abrir</b>.</div>
			</div>
			<div class="rodape" id="rodape"></div>
			<div class="carregando"><div class="spin"></div><span id="txtCarregando">Consultando...</span></div>
		</div>
	</div>

	<!-- JANELA (mensagens, confirmações e formulários) -->
	<div id="modal" class="modal-fundo" style="display:none">
		<div class="modal" role="dialog" aria-labelledby="modalTitulo">
			<div class="modal-topo">
				<span id="modalTitulo"></span>
				<button type="button" class="modal-fecha" id="modalFecha" title="Fechar (Esc)">&times;</button>
			</div>
			<div class="modal-corpo" id="modalCorpo"></div>
			<div class="modal-rodape" id="modalRodape"></div>
		</div>
	</div>

	<script type="text/javascript">
/* inventarioDiario.js */
/* =====================================================================================
   AGRISAN - INVENTÁRIO DIÁRIO: "CONTAGEM DE ESTOQUE" (inventarioDiario.jsp)
   Baseado no dash "Inventário Horos - Contagem de Estoque". Diferenças: sem "Imprimir fichas"; totais no rodapé
   (estoque atual TGFEST, cópia e cada contagem, dos itens exibidos); abre na cópia mais recente da empresa.
   Complementa as rotinas de bloqueio e de filtro dos produtos que giraram no dia anterior (geram a cópia do dia).

   TGFCTE: cópia = SEQUENCIA 1 na data da cópia; contagem N = SEQUENCIA N + 1 na data da contagem.
   Leitura com o executeQuery do Sankhya (todos os valores como parâmetros "?").
   Gravação pelos botões de ação Java da instância ContagemEstoque (ActionButtonsSP.executeJava):
     gravarContagemItens   - quantidades digitadas na contagem em digitação
     incluirItemInventario - produto que não está na cópia (NROCONTAGEM = contagem em digitação)
     removerItensInventario- tira itens do inventário (cópia e contagens)
     gerarContagemFinal    - marca/gera a contagem final (AD_CONTFINAL = 'S')
   Ajuste de estoque pelos serviços nativos da tela "Ajuste de Estoque" (mgeinvent):
     AjusteEstoqueSP.gerarZero e AjusteEstoqueSP.ajustarEstoque
   Os IDs dos botões são lidos da TSIBTA ao abrir (pela classe Java), e não ficam fixos no código.

   Observação para o build: não usar template string com cifrão+chave, nem as sequências de
   fechamento de script/JSP (o build.ps1 embute este arquivo no JSP).
   ===================================================================================== */
(function () {
	'use strict';

	var VERSAO = '2026-12-04b';
	var LOG = '[Inventário Diário]';
	/* Botões de ação Java usados pela tela (instância ContagemEstoque). O ID de cada botão muda de uma base para outra
	   (teste x produção), por isso não fica fixo: ao abrir, o dashboard lê a TSIBTA e acha cada botão pela classe Java
	   (br.com.sankhya.hability.agrisan.actionbutton.<classe>). Ver carregaAcoes(). */
	var PACOTE_JAVA = 'br.com.sankhya.hability.agrisan.actionbutton.';
	var INSTANCIA_ACOES = 'ContagemEstoque';
	var CLASSES = {
		gerarFinal: 'gerarContagemFinal', remover: 'removerItensInventario', incluir: 'incluirItemInventario',
		gravar: 'gravarContagemItens', controle: 'alterarControleContagem', desfazerFinal: 'desfazerContagemFinal',
		agenda: 'salvarAgendaInventario'
	};
	var NOMES_ACOES = {
		gerarFinal: 'Gerar Contagem Final', remover: 'Remover Item', incluir: 'Incluir Item',
		gravar: 'Gravar Contagem Itens', controle: 'Alterar Controle', desfazerFinal: 'Desfazer Contagem Final',
		agenda: 'Salvar Agenda Inventário'
	};
	var LOTE = 300;                 // itens por chamada de gravação / remoção
	var DEC_PADRAO = 2;             // casas decimais quando o produto não tem TGFPRO.DECQTD
	var CHAVE_PREF = 'agrisanInventarioDiario|pref|v1';

	// telas nativas cujas licenças o dashboard usa (ver "LICENÇA" abaixo)
	var RECURSOS = {
		contagem: { resourceID: 'br.com.sankhya.mgeinvent.cad.ContagemEstoque', application: 'ContagemEstoque', nome: 'Contagem de Estoque' },
		ajuste: { resourceID: 'br.com.sankhya.mgeinvent.ajuste.estoque', application: 'AjusteEstoque', nome: 'Ajuste de Estoque' }
	};
	// "Preço unitário" do Ajuste de Estoque nativo (mesma lista e códigos da tela nativa)
	var PRECOS = [
		['TOP', 'Usar o preço informado na TOP'], ['P', 'Preço de venda'], ['R', 'Último custo de reposição'],
		['V', 'Último custo variável'], ['L', 'Último custo gerencial'], ['E', 'Último custo de entrada com ICMS'],
		['S', 'Último custo de entrada sem ICMS'], ['G', 'Último custo médio gerencial'], ['M', 'Último custo médio sem ICMS'],
		['Z', 'Último custo médio com ICMS']
	];

	function $(id) { return document.getElementById(id); }
	function txt(s) { return s === null || s === undefined ? '' : String(s).trim(); }
	function esc(s) {
		return String(s === null || s === undefined ? '' : s).replace(/&/g, '&amp;').replace(/</g, '&lt;')
			.replace(/>/g, '&gt;').replace(/"/g, '&quot;');
	}
	function val(v) { return v && typeof v === 'object' && Object.prototype.hasOwnProperty.call(v, '$') ? v.$ : v; }
	function num(s) {
		s = val(s);
		if (s === null || s === undefined) return null;
		if (typeof s === 'number') return isFinite(s) ? s : null;
		s = String(s).trim();
		if (s === '') return null;
		var n = Number(s);
		return isFinite(n) ? n : null;
	}
	// entrada pt-BR: "1.894,5" / "1894,5" / "1894.5" -> 1894.5 (NaN se inválido)
	function lerNum(s) {
		var t = String(s || '').trim().replace(/\s/g, '');
		if (t === '') return null;
		if (t.indexOf(',') >= 0) t = t.replace(/\./g, '').replace(',', '.');
		else if (/^-?\d{1,3}(\.\d{3})+$/.test(t)) t = t.replace(/\./g, '');
		var n = Number(t);
		return isNaN(n) ? NaN : n;
	}
	function casasDigitadas(s) {
		var t = String(s || '').trim().replace(/\s/g, '');
		if (t.indexOf(',') >= 0) t = t.replace(/\./g, '').replace(',', '.');
		var p = t.split('.');
		return p.length > 1 ? p[p.length - 1].length : 0;
	}
	// formatação com as casas decimais do produto (TGFPRO.DECQTD)
	var fmtCache = {};
	function formatador(dec, exibir) {
		var k = dec + (exibir ? 'e' : 'i');
		if (!fmtCache[k]) {
			fmtCache[k] = exibir
				? new Intl.NumberFormat('pt-BR', { minimumFractionDigits: dec, maximumFractionDigits: dec })
				: new Intl.NumberFormat('pt-BR', { minimumFractionDigits: 0, maximumFractionDigits: dec, useGrouping: false });
		}
		return fmtCache[k];
	}
	function fq(v, dec) { return v === null || v === undefined || !isFinite(v) ? '' : formatador(dec === undefined ? DEC_PADRAO : dec, true).format(v); }
	function fin(v, dec) { return v === null || v === undefined || !isFinite(v) ? '' : formatador(dec === undefined ? DEC_PADRAO : dec, false).format(v); }
	function arred(v, dec) { var f = Math.pow(10, dec); return Math.round(v * f) / f; }
	function numEnvio(n) { return String(Math.round(n * 1e6) / 1e6); }
	function ord(n) { return n + 'ª'; }
	function semAcento(s) { return String(s || '').normalize ? String(s || '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toUpperCase() : String(s || '').toUpperCase(); }
	function log() { try { console.log.apply(console, [LOG].concat([].slice.call(arguments))); } catch (e) { /* sem console */ } }
	function hojeBr() { var d = new Date(); return ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) + '/' + d.getFullYear(); }

	/* ---------- MENSAGENS DO SERVIDOR (podem vir em base64, com <br>, tags e entidades) ---------- */
	function talvezBase64(s) {
		var t = s.replace(/\s+/g, '');
		if (t.length < 12 || t.length % 4 !== 0 || !/^[A-Za-z0-9+\/]+={0,2}$/.test(t)) return s;
		try {
			var bin = atob(t), bytes = new Uint8Array(bin.length), i, r;
			for (i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
			try { r = new TextDecoder('utf-8', { fatal: true }).decode(bytes); } catch (e) { r = new TextDecoder('iso-8859-1').decode(bytes); }
			return /[\x00-\x08\x0E-\x1F]/.test(r) ? s : r;
		} catch (e) { return s; }
	}
	var decodificador = document.createElement('textarea');
	function limpaMsg(m) {
		m = val(m);
		if (m === null || m === undefined) return '';
		var s = typeof m === 'string' ? m : JSON.stringify(m);
		s = talvezBase64(s);
		s = s.replace(/<br\s*\/?>/gi, '\n').replace(/<\/(p|div|li)>/gi, '\n').replace(/<[^>]+>/g, '');
		decodificador.innerHTML = s;
		s = decodificador.value;
		return s.replace(/\n{3,}/g, '\n\n').trim();
	}
	function htmlMsg(s) { return esc(s).replace(/\n/g, '<br>'); }

	/* ---------- CONSULTAS (executeQuery do Sankhya) ---------------------------------------
	   O retorno do executeQuery varia com a versão do Sankhya (ver LEIAME do dash Curva ABC MP). */
	function textoErro(m) {
		if (m === null || m === undefined) return 'erro desconhecido';
		if (typeof m === 'string') return m;
		var t = m.statusMessage || m.message || m.msg || (m.responseText ? String(m.responseText).substr(0, 300) : '');
		if (t) return limpaMsg(t);
		try { t = JSON.stringify(m); } catch (e) { t = ''; }
		if (!t || !/"[^"]*":"[^"]+"/.test(t)) return 'O Sankhya não conseguiu ler o retorno da consulta (sem detalhes: ' + (t || String(m)) + '). Veja o console (F12).';
		return t;
	}
	function attr(o, nome) {
		if (!o || typeof o !== 'object') return o;
		var cands = [nome, '_' + nome, '@' + nome, '$' + nome];
		for (var i = 0; i < cands.length; i++) if (o[cands[i]] !== undefined) return o[cands[i]];
		if (o.$ && typeof o.$ === 'object' && o.$[nome] !== undefined) return o.$[nome];
		if (o.attributes && o.attributes[nome] !== undefined) return o.attributes[nome];
		return undefined;
	}
	function lista(v) { return v === null || v === undefined ? [] : (Array.isArray(v) ? v : [v]); }
	function xmlParaLinhas(texto) {
		var doc = new DOMParser().parseFromString(texto, 'text/xml');
		var resp = doc.getElementsByTagName('serviceResponse')[0];
		if (resp && resp.getAttribute('status') !== '1') {
			var msg = doc.getElementsByTagName('statusMessage')[0];
			throw new Error(msg ? msg.textContent : 'status ' + resp.getAttribute('status'));
		}
		return Array.prototype.map.call(doc.getElementsByTagName('line'), function (ln) {
			var o = {};
			Array.prototype.forEach.call(ln.getElementsByTagName('column'), function (c) { o[c.getAttribute('name')] = c.getAttribute('value'); });
			return o;
		});
	}
	function normalizaLinhas(v, prof) {
		prof = prof || 0;
		if (prof > 6 || v === null || v === undefined || v === '') return [];
		if (typeof v === 'string') {
			var s = v.trim();
			if (s.charAt(0) === '<') return xmlParaLinhas(s);
			return normalizaLinhas(JSON.parse(s), prof + 1);
		}
		if (Array.isArray(v)) {
			if (!v.length || (typeof v[0] === 'object' && !Array.isArray(v[0]))) return v;
			throw new Error('lista sem nomes de colunas');
		}
		if (typeof v !== 'object') throw new Error('retorno do tipo ' + typeof v);
		var env = v.responseBody || v.serviceResponse || v.result || v.data;
		if (env && env !== v && typeof env === 'object' && !Array.isArray(env)) return normalizaLinhas(env, prof + 1);
		var meta = v.fieldsMetadata || (Array.isArray(v.metadata) ? v.metadata : null) || v.columns;
		if (meta && Array.isArray(v.rows)) {
			var nomes = meta.map(function (m) { return typeof m === 'string' ? m : attr(m, 'name'); });
			return v.rows.map(function (r) {
				if (!Array.isArray(r)) return r;
				var o = {}; nomes.forEach(function (n, i) { o[n] = r[i]; }); return o;
			});
		}
		if (Array.isArray(v.rows)) return normalizaLinhas(v.rows, prof + 1);
		if (v.metadata && v.entity === undefined && v.line === undefined) return [];
		if (v.entity !== undefined || v.line !== undefined) {
			var linhas = v.line !== undefined ? v.line : (v.entity && v.entity.line);
			return lista(linhas).map(function (ln) {
				var o = {};
				lista(ln && (ln.column || ln.columns)).forEach(function (c) {
					var nome = attr(c, 'name');
					if (nome !== undefined) o[nome] = attr(c, 'value');
				});
				return o;
			});
		}
		var ks = Object.keys(v);
		if (ks.length && ks.every(function (k) { return /^\d+$/.test(k); })) return ks.map(function (k) { return v[k]; });
		for (var i = 0; i < ks.length; i++) {
			var x = v[ks[i]];
			if (x === null || x === undefined || x === '' || typeof x === 'function') continue;
			if (typeof x === 'string' && !/^\s*[\[{<]/.test(x)) continue;
			if (typeof x !== 'string' && typeof x !== 'object') continue;
			try { return normalizaLinhas(x, prof + 1); } catch (e) { /* tenta o próximo campo */ }
		}
		throw new Error('formato não reconhecido (chaves: ' + ks.slice(0, 8).join(', ') + ')');
	}
	// consulta -> Promise com [{COLUNA: valor}]
	function consulta(sql, params) {
		return new Promise(function (ok, falha) {
			if (typeof window.executeQuery !== 'function') { falha(new Error('executeQuery não disponível. Abra o dashboard pelo Sankhya.')); return; }
			window.executeQuery(sql, params || [], function (valor) {
				setTimeout(function () {
					try { ok(normalizaLinhas(valor) || []); }
					catch (e) {
						var amostra = '';
						try { amostra = (typeof valor === 'string' ? valor : JSON.stringify(valor)).substr(0, 200); } catch (x) { amostra = String(valor); }
						falha(new Error('Retorno da consulta em formato inesperado: ' + e.message + ' - início: ' + amostra));
					}
				}, 0);
			}, function (msg) {
				try { console.error(LOG, 'executeQuery', msg, sql); } catch (x) { /* sem console */ }
				setTimeout(function () { falha(new Error(textoErro(msg))); }, 0);
			});
		});
	}
	function pI(v) { return { value: String(v), type: 'I' }; }
	function pS(v) { return { value: String(v), type: 'S' }; }
	// descrições com quebra de linha, tab, aspas ou barra invertida quebram o JSON do executeQuery
	function limpa(col) { return "TRANSLATE(" + col + ", CHR(10) || CHR(13) || CHR(9) || CHR(34) || CHR(92), '     ')"; }

	var SQL_EMP = "SELECT CODEMP, " + limpa('NOMEFANTASIA') + " AS NOMEFANTASIA FROM TSIEMP ORDER BY CODEMP";
	var SQL_COPIAS =
		"SELECT * FROM (SELECT TO_CHAR(DTCONTAGEM, 'DD/MM/YYYY') AS DATA, COUNT(1) AS LINHAS " +
		"  FROM TGFCTE WHERE CODEMP = ? AND SEQUENCIA = 1 " +
		" GROUP BY DTCONTAGEM ORDER BY DTCONTAGEM DESC) WHERE ROWNUM <= 90"; // inventário diário: últimas 90 cópias
	var SQL_DTCONT =
		"SELECT TO_CHAR(DTCONTAGEM, 'DD/MM/YYYY') AS DATA, MAX(SEQUENCIA) - 1 AS NCONT " +
		"  FROM TGFCTE WHERE CODEMP = ? AND SEQUENCIA > 1 AND DTCONTAGEM >= TO_DATE(?, 'DD/MM/YYYY') " +
		" GROUP BY DTCONTAGEM ORDER BY DTCONTAGEM";
	// FINAL: AD_CONTFINAL da contagem final (gerarContagemFinal): 'S' = gerada (sequência nova), 'M' = digitada e só marcada
	var SQL_SEQS =
		"SELECT SEQUENCIA, MAX(CASE WHEN AD_CONTFINAL IN ('S', 'M') THEN AD_CONTFINAL END) AS FINAL FROM TGFCTE " +
		" WHERE CODEMP = ? AND DTCONTAGEM = TO_DATE(?, 'DD/MM/YYYY') AND SEQUENCIA > 1 GROUP BY SEQUENCIA ORDER BY SEQUENCIA";
	var SQL_PROD =
		"SELECT * FROM (SELECT CODPROD, " + limpa('DESCRPROD') + " AS DESCRPROD, CODVOL, " + limpa('REFERENCIA') + " AS REFERENCIA " +
		"  FROM TGFPRO WHERE ATIVO = 'S' AND (TO_CHAR(CODPROD) = ? OR UPPER(DESCRPROD) LIKE ? OR UPPER(REFERENCIA) LIKE ?) " +
		" ORDER BY DESCRPROD) WHERE ROWNUM <= 50";
	var SQL_LOCAL = "SELECT " + limpa('DESCRLOCAL') + " AS DESCRLOCAL FROM TGFLOC WHERE CODLOCAL = ?";

	/* item = CODEMP/CODLOCAL/CODPROD/CODPARC/CONTROLE (mesma chave do Ajuste nativo); uma coluna por contagem.
	   ESTATUAL = estoque atual do item (TGFEST.ESTOQUE, todos os TIPOs), para o "Total Estoque" do rodapé. */
	function sqlPrincipal(seqs) {
		var cols = seqs.map(function (s) { return ", SUM(CASE WHEN T.ORIG = 'N' AND T.SEQUENCIA = " + s + " THEN T.QTD END) AS Q" + s; }).join('');
		var colsFora = seqs.map(function (s) { return ', X.Q' + s; }).join('');
		return "SELECT X.CODLOCAL, X.CODPROD, X.CONTROLE, X.CODPARC, X.TIPO, X.NACOPIA, X.QCOPIA" + colsFora + ", NVL(EST.ESTOQUE, 0) AS ESTATUAL, " +
			"       " + limpa('PRO.DESCRPROD') + " AS DESCRPROD, PRO.CODVOL, PRO.DECQTD, NVL(PRO.CODPARCCONSIG, 0) AS CODPARCCONSIG, " +
			"       " + limpa('PRO.REFERENCIA') + " AS REFERENCIA, " +
			"       PRO.CODGRUPOPROD, " + limpa('GRU.DESCRGRUPOPROD') + " AS DESCRGRUPOPROD, " +
			"       " + limpa('LOC.DESCRLOCAL') + " AS DESCRLOCAL, " + limpa('PAR.NOMEPARC') + " AS NOMEPARC " +
			"  FROM (SELECT T.CODLOCAL, T.CODPROD, T.CONTROLE, T.CODPARC, " +
			"               MAX(T.TIPO) AS TIPO, MAX(CASE WHEN T.ORIG = 'C' THEN 1 ELSE 0 END) AS NACOPIA, " +
			"               SUM(CASE WHEN T.ORIG = 'C' THEN T.QTD END) AS QCOPIA" + cols +
			"          FROM (SELECT 'C' AS ORIG, CODLOCAL, CODPROD, CONTROLE, CODPARC, TIPO, SEQUENCIA, NVL(QTDESTUNCAD, QTDEST) AS QTD " +
			"                  FROM TGFCTE WHERE CODEMP = ? AND DTCONTAGEM = TO_DATE(?, 'DD/MM/YYYY') AND SEQUENCIA = 1 " +
			"                UNION ALL " +
			"                SELECT 'N' AS ORIG, CODLOCAL, CODPROD, CONTROLE, CODPARC, TIPO, SEQUENCIA, NVL(QTDESTUNCAD, QTDEST) AS QTD " +
			"                  FROM TGFCTE WHERE CODEMP = ? AND DTCONTAGEM = TO_DATE(?, 'DD/MM/YYYY') AND SEQUENCIA > 1) T " +
			"         GROUP BY T.CODLOCAL, T.CODPROD, T.CONTROLE, T.CODPARC) X " +
			" INNER JOIN TGFPRO PRO ON PRO.CODPROD = X.CODPROD " +
			"  LEFT JOIN TGFGRU GRU ON GRU.CODGRUPOPROD = PRO.CODGRUPOPROD " +
			"  LEFT JOIN TGFLOC LOC ON LOC.CODLOCAL = X.CODLOCAL " +
			"  LEFT JOIN TGFPAR PAR ON PAR.CODPARC = X.CODPARC " +
			"  LEFT JOIN (SELECT CODLOCAL, CODPROD, CONTROLE, CODPARC, SUM(ESTOQUE) AS ESTOQUE " +
			"               FROM TGFEST WHERE CODEMP = ? GROUP BY CODLOCAL, CODPROD, CONTROLE, CODPARC) EST " +
			"         ON EST.CODLOCAL = X.CODLOCAL AND EST.CODPROD = X.CODPROD AND EST.CONTROLE = X.CONTROLE AND EST.CODPARC = X.CODPARC " +
			" ORDER BY PRO.DESCRPROD, X.CODPROD, X.CONTROLE, X.CODLOCAL, X.CODPARC";
	}

	/* ---------- SERVIÇOS DO SANKHYA ------------------------------------------------------- */
	var prm = $('prm');
	var contador = 2000;
	function achaSessao() {
		var w = window, n = 0, m;
		while (w && n < 8) {
			try {
				m = /[?&]mgeSession=([^&#]+)/.exec(w.location.search || '') || /[?&]mgeSession=([^&#]+)/.exec(w.location.hash || '');
				if (m) return decodeURIComponent(m[1]);
			} catch (e) { break; }
			if (w === w.parent) break;
			w = w.parent; n++;
		}
		return (prm.getAttribute('data-sessao') || '').split('.')[0];
	}
	// resourceID / application da página que abriga o dashboard (lidos da URL das janelas acima)
	function achaRecurso() {
		var w = window, n = 0, m, a;
		while (w && n < 8) {
			try {
				var q = (w.location.search || '') + '&' + (w.location.hash || '');
				m = /[?&#]resourceID=([^&#]+)/.exec(q);
				if (m) {
					a = /[?&#]application=([^&#]+)/.exec(q);
					return { resourceID: decodeURIComponent(m[1]), application: a ? decodeURIComponent(a[1]) : '', nome: 'dashboard' };
				}
			} catch (e) { break; }
			if (w === w.parent) break;
			w = w.parent; n++;
		}
		return { resourceID: '', application: '', nome: 'dashboard' };
	}
	var sessao = '', recursoDash = { resourceID: '', application: '', nome: 'dashboard' };

	/* LICENÇA: os serviços só aceitam o resourceID de uma tela aberta na sessão (o do dashboard em preview é recusado:
	   "A sessão com o serviço de autenticação da licença expirou ou é inválida"). As chamadas usam o recurso da tela
	   nativa correspondente (Contagem de Estoque para os botões de ação, Ajuste de Estoque para o ajuste). Ao receber o
	   erro de licença, o dashboard faz o mesmo que o menu (WorkspaceSP.openItemMenu + carga da página do "onclick") e
	   repete a chamada, como no dash Apontamento de Produção. Ao fechar, libera as licenças que ele mesmo abriu. */
	var licencas = {}, licencasAbertas = {};
	function ehErroLicenca(msg) { return /licen[cç]a/i.test(msg || '') && /expirou|inv[aá]lida/i.test(msg || ''); }
	function urlWorkspace(servico) {
		contador++;
		return window.location.origin + '/mge/service.sbr?serviceName=' + servico + '&counter=' + contador + '&application=workspace'
			+ (sessao ? '&mgeSession=' + encodeURIComponent(sessao) : '');
	}
	function abreLicenca(rec) {
		if (licencas[rec.resourceID]) return licencas[rec.resourceID];
		licencas[rec.resourceID] = fetch(urlWorkspace('WorkspaceSP.openItemMenu'), {
			method: 'POST', credentials: 'include', headers: { 'Content-Type': 'text/xml; charset=UTF-8' },
			body: '<serviceRequest serviceName="WorkspaceSP.openItemMenu"><requestBody><itemMenu resourceID="' + rec.resourceID
				+ '"/><clientEventList/></requestBody></serviceRequest>'
		}).then(function (r) { return r.text(); }).then(function (t) {
			if (/status="1"/.test(t)) licencasAbertas[rec.resourceID] = true;
			var st = /status="([^"]*)"/.exec(t);
			log('openItemMenu', rec.resourceID, 'status', st ? st[1] : '?');
			var js = /<json><!\[CDATA\[([\s\S]*?)\]\]><\/json>/.exec(t), item = null;
			try { item = js ? JSON.parse(js[1]) : null; } catch (e) { item = null; }
			if (!item || !item.onclick) return;
			return fetch(window.location.origin + item.onclick, { credentials: 'include' }).then(function (r) { log('página da tela HTTP', r.status); });
		}).then(null, function (e) { log('falha ao abrir a licença', rec.resourceID, e && e.message); });
		return licencas[rec.resourceID];
	}
	function fechaLicencas() {
		Object.keys(licencasAbertas).forEach(function (rid) {
			delete licencasAbertas[rid];
			var corpo = '<serviceRequest serviceName="WorkspaceSP.closeItemMenu"><requestBody><resources><resource id="' + rid
				+ '"/></resources><clientEventList/></requestBody></serviceRequest>';
			var url = urlWorkspace('WorkspaceSP.closeItemMenu');
			try { if (navigator.sendBeacon && navigator.sendBeacon(url, new Blob([corpo], { type: 'text/xml; charset=UTF-8' }))) return; } catch (e) { /* segue com fetch */ }
			try { fetch(url, { method: 'POST', credentials: 'include', keepalive: true, headers: { 'Content-Type': 'text/xml; charset=UTF-8' }, body: corpo }); } catch (e) { /* */ }
		});
	}
	// chamada JSON a um serviço -> Promise { msg, corpo }
	function requisita(modulo, servico, requestBody, rec, nome) {
		contador++;
		var url = window.location.origin + '/' + modulo + '/service.sbr?serviceName=' + encodeURIComponent(servico) + '&counter=' + contador
			+ (rec.application ? '&application=' + encodeURIComponent(rec.application) : '')
			+ '&outputType=json&preventTransform=false'
			+ (sessao ? '&mgeSession=' + encodeURIComponent(sessao) : '')
			+ (rec.resourceID ? '&resourceID=' + encodeURIComponent(rec.resourceID) : '') + '&vss=1';
		return fetch(url, {
			method: 'POST', credentials: 'include',
			headers: { 'Content-Type': 'application/json; charset=UTF-8', 'Accept': 'application/json, text/plain, */*' },
			body: JSON.stringify({ serviceName: servico, requestBody: requestBody })
		}).then(function (resp) {
			return resp.text().then(function (t) {
				var j;
				try { j = JSON.parse(t); } catch (e) {
					throw new Error('Resposta inválida do servidor (' + nome + ', HTTP ' + resp.status + ').'
						+ (resp.status === 401 || resp.status === 403 || /login/i.test(t) ? '\nA sessão pode ter expirado: feche e abra o dashboard novamente.' : ''));
				}
				var st = String(j.status), msg = limpaMsg(j.statusMessage);
				log(nome, 'status', st, msg);
				if (st === '3') throw new Error('Sessão expirada ou não autorizada. Feche e abra o dashboard novamente.' + (msg ? '\n\n' + msg : ''));
				if (st === '0') throw new Error(msg || ('Erro ao executar ' + nome + '.'));
				return { msg: msg, corpo: j.responseBody || {} };
			});
		}, function () {
			throw new Error('Falha de comunicação com o servidor (' + nome + '). Verifique a conexão.');
		});
	}
	// executa fn(rec) com o recurso da tela; no erro de licença abre a licença e repete; por último, o recurso do dashboard
	function comLicenca(rec, nome, fn) {
		return fn(rec).then(null, function (e) {
			if (!ehErroLicenca(e.message)) throw e;
			log(nome, 'erro de licença: abrindo a tela', rec.nome);
			delete licencas[rec.resourceID];
			return abreLicenca(rec).then(function () { return fn(rec); }).then(null, function (e2) {
				if (!ehErroLicenca(e2.message) || !recursoDash.resourceID) throw e2;
				log(nome, 'ainda sem licença: tentando o recurso do dashboard', recursoDash.resourceID);
				return fn(recursoDash).then(null, function () {
					throw new Error(e2.message + '\n\nO dashboard tentou abrir a licença da tela "' + rec.nome + '" e não conseguiu. '
						+ 'Abra essa tela pelo menu (deixe-a aberta) e tente de novo. Detalhes no console (F12).');
				});
			});
		});
	}
	/* IDs dos botões de ação: lidos da TSIBTA (botões da instância ContagemEstoque), pela classe Java gravada na
	   configuração do botão (CONFIG). O mesmo pacote serve para a base de teste e a de produção. */
	var SQL_ACOES =
		"SELECT IDBTNACAO, " + limpa('DESCRICAO') + " AS DESCRICAO, " +
		"       REGEXP_SUBSTR(DBMS_LOB.SUBSTR(CONFIG, 4000, 1), 'actionbutton[.]([A-Za-z0-9_]+)', 1, 1, NULL, 1) AS CLASSE " +
		"  FROM TSIBTA WHERE NOMEINSTANCIA = ? ORDER BY IDBTNACAO";
	var acoes = {}, acoesCarga = null, acoesErro = '';
	function carregaAcoes() {
		if (acoesCarga) return acoesCarga;
		acoesCarga = consulta(SQL_ACOES, [pS(INSTANCIA_ACOES)]).then(function (rows) {
			acoes = {};
			Object.keys(CLASSES).forEach(function (k) {
				var achados = rows.filter(function (r) { return txt(r.CLASSE) === CLASSES[k]; });
				if (achados.length) acoes[k] = { id: txt(achados[0].IDBTNACAO), descr: txt(achados[0].DESCRICAO), repetidos: achados.length };
			});
			log('botões de ação (' + INSTANCIA_ACOES + ')', JSON.stringify(acoes));
		}, function (e) {
			acoesErro = e.message || String(e);
			acoesCarga = null; // tenta de novo na próxima ação
			log('falha ao ler os botões de ação', acoesErro);
		});
		return acoesCarga;
	}
	function idAcao(chave) {
		return carregaAcoes().then(function () {
			var a = acoes[chave];
			if (a) return a.id;
			throw new Error('O botão de ação "' + NOMES_ACOES[chave] + '" não foi encontrado nesta base.\n\n'
				+ 'Cadastre na instância ' + INSTANCIA_ACOES + ' (Dicionário de Dados > Ações) um botão do tipo Rotina Java com a classe '
				+ PACOTE_JAVA + CLASSES[chave] + ' e abra o dashboard de novo.'
				+ (acoesErro ? '\n\nErro ao ler os botões (TSIBTA): ' + acoesErro : ''));
		});
	}
	// botão de ação Java (pela chave em CLASSES) -> Promise com a mensagem de retorno. params: [{ n, t: 'I'|'S'|'D'|'F', v }]
	function chamaAcao(chave, nome, params) {
		return idAcao(chave).then(function (id) { return executaAcao(id, nome, params); });
	}
	function executaAcao(id, nome, params) {
		var corpo = {
			javaCall: {
				actionID: String(id), refreshType: 'NONE',
				params: { param: params.map(function (p) { return { type: p.t, paramName: p.n, $: p.v === null || p.v === undefined ? '' : p.v }; }) }
			},
			clientEventList: { clientEvent: [{ $: 'br.com.sankhya.actionbutton.clientconfirm' }] }
		};
		return comLicenca(RECURSOS.contagem, nome, function (rec) {
			return requisita('mge', 'ActionButtonsSP.executeJava', corpo, rec, nome);
		}).then(function (r) { return r.msg; });
	}
	// executa lotes em sequência; para no primeiro erro (os lotes anteriores já ficaram gravados)
	function emLotes(itens, fn) {
		var msgs = [], feitos = [], i = 0;
		function proximo() {
			if (i >= itens.length) return Promise.resolve({ msgs: msgs, feitos: feitos });
			var lote = itens.slice(i, i + LOTE);
			return fn(lote).then(function (msg) {
				msgs.push(msg); feitos = feitos.concat(lote); i += LOTE;
				return proximo();
			}, function (e) { e.feitos = feitos; e.msgs = msgs; throw e; });
		}
		return proximo();
	}

	/* ---------- ESTADO ---------------------------------------------------------------- */
	var estado = {
		emp: '', nomeEmp: '', copia: '', dtCont: '',
		seqs: [],          // sequências gravadas (> 1) na data da contagem
		planejadas: 0,     // contagens abertas pelo "+ Contagens" (até a Nª), ainda sem linhas gravadas; guardado no navegador por inventário
		ativa: 0,          // contagem em digitação (1, 2, 3...)
		final: 0,          // contagem final (AD_CONTFINAL 'S' ou 'M'); com ela o inventário fica só para consulta
		finalTipo: '',     // 'S' = gerada (desfazer exclui) / 'M' = digitada e só marcada (desfazer desmarca)
		conf: { a: 0, b: 0, segue: true }, // confronto da coluna Diferença: b - a (0 = cópia, N = Nª contagem); segue = b acompanha a ativa
		itens: [], porChave: {},
		pend: {},          // chave -> texto digitado ('' = apagar a quantidade da contagem)
		erros: {},         // chave -> mensagem (quantidade inválida)
		pendCtl: {},       // chave -> controle (lote) novo digitado, ainda não gravado ('' = sem controle)
		errosCtl: {},      // chave -> mensagem (controle inválido)
		sel: {},           // chave -> true (itens marcados)
		busca: '', naoCont: false, comDiv: false,
		temParc: false, carregado: false
	};
	function chaveItem(it) { return [it.codLocal, it.codProd, it.controle, it.codParc].join('\u0001'); }
	function contagensGravadas() { return estado.seqs.map(function (s) { return s - 1; }); }
	function maiorGravada() { var g = contagensGravadas(); return g.length ? g[g.length - 1] : 0; }
	/* Colunas de contagem: 1ª até a maior entre a última gravada e as abertas pelo "+ Contagens" (sem contagem: a 1ª).
	   Contagem sem linhas gravadas = "nova": só passa a existir na TGFCTE com a 1ª quantidade salva.
	   Com contagem final, só as gravadas. */
	function contagens() {
		var max = estado.final ? maiorGravada() : Math.max(maiorGravada(), estado.planejadas, 1);
		var c = [];
		for (var i = 1; i <= max; i++) c.push(i);
		return c;
	}
	function ehNova(c) { return contagensGravadas().indexOf(c) < 0; }
	// contagens abertas no navegador, por inventário (empresa / cópia / data da contagem)
	function chavePlanejadas() { return CHAVE_PREF + '|planejadas|' + estado.emp + '|' + estado.copia + '|' + estado.dtCont; }
	function lePlanejadas() { try { return parseInt(window.localStorage.getItem(chavePlanejadas()) || '0', 10) || 0; } catch (e) { return 0; } }
	function gravaPlanejadas(n) {
		estado.planejadas = n;
		try { if (n > maiorGravada()) window.localStorage.setItem(chavePlanejadas(), String(n)); else window.localStorage.removeItem(chavePlanejadas()); } catch (e) { /* sem storage */ }
	}
	// pendências = quantidades + controles digitados e ainda não gravados
	function qtdPend() { return Object.keys(estado.pend).length + Object.keys(estado.pendCtl).length; }
	function limpaPendencias() { estado.pend = {}; estado.erros = {}; estado.pendCtl = {}; estado.errosCtl = {}; }
	// item com alguma linha de contagem (o controle só pode ser trocado nas contagens)
	function temContagem(it) { return estado.seqs.some(function (s) { return it.q[s] !== null && it.q[s] !== undefined; }); }
	function temPend(it) { return Object.prototype.hasOwnProperty.call(estado.pend, it.k); }

	// quantidade que vale na contagem c: a última gravada até c (como o Ajuste nativo); com a digitação pendente
	function efetivo(it, c, comPend) {
		for (var n = c; n >= 1; n--) {
			if (comPend && n === estado.ativa && temPend(it)) {
				var p = estado.pend[it.k];
				if (p !== '') { var v = lerNum(p); return isNaN(v) ? null : { v: v, c: n }; }
				continue;
			}
			var q = it.q[n + 1];
			if (q !== null && q !== undefined) return { v: q, c: n };
		}
		return null;
	}
	function contadoNaAtiva(it) {
		if (temPend(it)) return estado.pend[it.k] !== '';
		var q = it.q[estado.ativa + 1];
		return q !== null && q !== undefined;
	}
	// lado do confronto: 0 = cópia (sem cópia = 0); N = quantidade que vale na Nª contagem (null = não contado)
	function valorLado(it, x) {
		if (x === 0) return it.naCopia && it.copia !== null ? it.copia : 0;
		var e = efetivo(it, x, true);
		return e ? e.v : null;
	}
	function diferenca(it) {
		var a = valorLado(it, estado.conf.a), b = valorLado(it, estado.conf.b);
		if (a === null || b === null) return null;
		return arred(b - a, it.dec);
	}
	function nomeLado(x, curto) { return x === 0 ? 'Cópia' : (curto ? ord(x) + ' cont.' : ord(x) + ' contagem'); }

	/* ---------- PREFERÊNCIAS ------------------------------------------------------------ */
	function lePref() { try { return JSON.parse(window.localStorage.getItem(CHAVE_PREF) || 'null') || {}; } catch (e) { return {}; } }
	function gravaPref(p) { try { var a = lePref(); Object.keys(p).forEach(function (k) { a[k] = p[k]; }); window.localStorage.setItem(CHAVE_PREF, JSON.stringify(a)); } catch (e) { /* sem storage */ } }

	/* ---------- INTERFACE: AVISOS, OCUPADO, JANELA -------------------------------------- */
	function aviso(html, tipo) {
		var a = $('aviso');
		if (!html) { a.style.display = 'none'; a.innerHTML = ''; return; }
		a.className = 'aviso' + (tipo === 'info' ? ' info' : '');
		a.innerHTML = html;
		a.style.display = '';
	}
	function ocupado(sim, texto) {
		document.querySelector('.painel-grid').classList.toggle('ocupado', !!sim);
		if (texto) $('txtCarregando').textContent = texto;
	}
	var modalAtual = null;
	/* abreModal({ titulo, corpo (html), tamanho: '' | 'larga', botoes: [{ rotulo, classe, acao: fn(corpoEl) -> false mantém aberta / Promise }] }) */
	function abreModal(cfg) {
		modalAtual = cfg;
		$('modalTitulo').textContent = cfg.titulo;
		$('modalCorpo').innerHTML = cfg.corpo;
		var m = document.querySelector('#modal .modal');
		m.classList.toggle('larga', cfg.tamanho === 'larga');
		var rod = $('modalRodape');
		rod.innerHTML = cfg.rodapeInfo ? '<span class="rod-info">' + cfg.rodapeInfo + '</span><span class="espaco"></span>' : '';
		(cfg.botoes || [{ rotulo: 'OK', classe: 'prim' }]).forEach(function (b) {
			var el = document.createElement('button');
			el.type = 'button';
			el.className = 'btn ' + (b.classe || '');
			el.innerHTML = (b.icone ? icone(b.icone) : '') + esc(b.rotulo);
			el.addEventListener('click', function () {
				var r = b.acao ? b.acao($('modalCorpo')) : undefined;
				if (r === false) return;
				if (r && typeof r.then === 'function') {
					[].forEach.call(rod.querySelectorAll('button'), function (x) { x.disabled = true; });
					r.then(function (manter) {
						[].forEach.call(rod.querySelectorAll('button'), function (x) { x.disabled = false; });
						if (manter !== false) fechaModal();
					}, function (e) {
						[].forEach.call(rod.querySelectorAll('button'), function (x) { x.disabled = false; });
						erroModal(e && e.message ? e.message : String(e));
					});
					return;
				}
				fechaModal();
			});
			rod.appendChild(el);
		});
		$('modal').style.display = '';
		var foco = $('modalCorpo').querySelector('input:not([type=radio]), select') || rod.querySelector('.prim') || rod.querySelector('button');
		if (foco) setTimeout(function () { foco.focus(); }, 30);
		if (cfg.aoAbrir) cfg.aoAbrir($('modalCorpo'));
	}
	function fechaModal() { $('modal').style.display = 'none'; $('modalCorpo').innerHTML = ''; modalAtual = null; }
	function erroModal(msg) {
		var e = $('modalCorpo').querySelector('.modal-erro');
		if (!e) { e = document.createElement('div'); e.className = 'modal-erro'; $('modalCorpo').appendChild(e); }
		e.innerHTML = htmlMsg(msg);
		e.scrollIntoView({ block: 'nearest' });
	}
	function mensagem(titulo, texto) { abreModal({ titulo: titulo, corpo: htmlMsg(texto) }); }
	function confirma(titulo, html, rotulo, classe) {
		return new Promise(function (ok) {
			abreModal({
				titulo: titulo, corpo: html,
				botoes: [{ rotulo: 'Cancelar', acao: function () { ok(false); } },
					{ rotulo: rotulo || 'Confirmar', classe: classe || 'prim', acao: function () { ok(true); } }]
			});
		});
	}
	function exigeSemPendencia(acao) {
		if (!qtdPend()) return true;
		mensagem('Quantidades não gravadas', 'Há ' + qtdPend() + ' quantidade(s) digitada(s) e ainda não gravada(s).\nSalve ou desfaça antes de ' + acao + '.');
		return false;
	}
	// ícones (SVG 16x16) dos botões
	var ICONES = {
		mais: 'M7 2h2v5h5v2H9v5H7V9H2V7h5z',
		lixo: 'M6 1h4l1 1h3v2H2V2h3l1-1zM3 5h10l-.9 10H3.9L3 5zm3 2v6h1.2V7H6zm2.8 0v6H10V7H8.8z',
		excel: 'M2 2h12v12H2V2zm1.2 1.2v2.6h3.6V3.2H3.2zm4.8 0v2.6h4.8V3.2H8zM3.2 7v2.6h3.6V7H3.2zM8 7v2.6h4.8V7H8zm-4.8 3.8v2h3.6v-2H3.2zm4.8 0v2h4.8v-2H8z',
		bandeira: 'M3 1h1.3v14H3V1zm2.3 1h8.2l-2 3 2 3H5.3V2z',
		ajuste: 'M4 1l3.2 3.2H5.1V11H2.9V4.2H.8L4 1zm8 14l-3.2-3.2h2.1V5h2.2v6.8h2.1L12 15z',
		salvar: 'M2 1h9.5L15 4.5V15H1V1h1zm2 1v4h7V2H4zm4 7a2 2 0 100 4 2 2 0 000-4z',
		desfazer: 'M5 3L1 7l4 4V8h5a3 3 0 010 6H8v1.6h2A4.6 4.6 0 0010 6.4H5V3z'
	};
	function icone(nome) { return '<svg class="ic" viewBox="0 0 16 16" aria-hidden="true"><path d="' + ICONES[nome] + '"/></svg>'; }

	/* ---------- LISTAS DO CABEÇALHO --------------------------------------------------- */
	function opcoes(sel, itens, valor) {
		sel.innerHTML = itens.map(function (o) { return '<option value="' + esc(o.v) + '">' + esc(o.l) + '</option>'; }).join('');
		if (valor !== undefined && itens.some(function (o) { return o.v === valor; })) sel.value = valor;
	}
	function carregaEmpresas() {
		return consulta(SQL_EMP).then(function (rows) {
			var pref = lePref();
			// sem empresa usada antes: a 1ª da preferência AD_INVDIAEMP
			var padrao = pref.emp || (dia.empresas.length ? dia.empresas[0] : undefined);
			opcoes($('selEmp'), rows.map(function (r) { return { v: txt(r.CODEMP), l: txt(r.CODEMP) + ' - ' + txt(r.NOMEFANTASIA) }; }), padrao);
			return carregaCopias();
		});
	}
	function carregaCopias() {
		var emp = $('selEmp').value;
		if (!emp) { opcoes($('selCopia'), []); opcoes($('selDtCont'), []); return Promise.resolve(); }
		return consulta(SQL_COPIAS, [pI(emp)]).then(function (rows) {
			// inventário diário: a cópia do dia pela agenda (sem ela, a mais recente); as anteriores ficam na lista para consulta
			var itens = rows.map(function (r) {
				var d = txt(r.DATA);
				return { v: d, l: d + '  (' + txt(r.LINHAS) + ' linhas)' + (dia.atual && d === dia.atual.dtCopia ? '  - do dia' : '') };
			});
			var doDia = dia.atual && itens.some(function (o) { return o.v === dia.atual.dtCopia; });
			opcoes($('selCopia'), itens, doDia ? dia.atual.dtCopia : (rows.length ? txt(rows[0].DATA) : undefined));
			if (!rows.length) { opcoes($('selDtCont'), []); aviso('Nenhuma cópia de estoque para a empresa ' + esc(emp) + '.', 'info'); return; }
			aviso(null);
			return carregaDatasContagem();
		});
	}
	// datas da contagem: as que já têm contagem a partir da cópia + a da contagem do dia (hoje), mesmo sem contagem gravada
	function carregaDatasContagem() {
		var emp = $('selEmp').value, copia = $('selCopia').value;
		if (!copia) { opcoes($('selDtCont'), []); return Promise.resolve(); }
		return consulta(SQL_DTCONT, [pI(emp), pS(copia)]).then(function (rows) {
			var itens = [{ v: copia, l: copia + '  (mesma da cópia)' }];
			rows.forEach(function (r) {
				var d = txt(r.DATA), n = txt(r.NCONT) + ' contagem(ns)';
				if (d === copia) itens[0].l = copia + '  (' + n + ')';
				else itens.push({ v: d, l: d + '  (' + n + ')' });
			});
			var doDia = dia.atual && copia === dia.atual.dtCopia;
			if (doDia) {
				var h = dia.atual.dtCont, it = itens.filter(function (o) { return o.v === h; })[0];
				if (it) it.l += '  - hoje';
				else itens.push({ v: h, l: h + '  (hoje)' });
				itens.sort(function (a, b) { return dataBr(a.v) - dataBr(b.v); });
			}
			var pref = lePref();
			opcoes($('selDtCont'), itens, doDia ? dia.atual.dtCont : (pref.emp === emp && pref.copia === copia ? pref.dtCont : copia));
		});
	}

	/* ---------- INVENTÁRIO DO DIA (preferências + agenda) -----------------------------------
	   Mesma regra do Java (inventarioDiarioUtil.Agenda.diaInventario): dia sem trabalho (domingo, sábado no SEG-SEX,
	   feriado) = sem inventário; senão cópia com a data do último dia de trabalho antes de hoje e contagem hoje. */
	var PREFS = { empresas: 'AD_INVDIAEMP', regime: 'AD_INVDIAREGIME', feriados: 'AD_INVDIAFERIAD' };
	var SQL_PREFS = "SELECT CHAVE, TO_CHAR(SUBSTR(TEXTO, 1, 4000)) AS TEXTO FROM TSIPAR WHERE CODUSU = 0 AND CHAVE IN (?, ?, ?)";
	var dia = { empresas: [], regime: 'SEG-SEX', feriados: {}, atual: null, prefsOk: false, erro: '' };
	var DIAS_SEM = ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'];
	function dataBr(s) { var p = String(s).split('/'); return new Date(Number(p[2]), Number(p[1]) - 1, Number(p[0])); }
	function fmtBr(d) { return ('0' + d.getDate()).slice(-2) + '/' + ('0' + (d.getMonth() + 1)).slice(-2) + '/' + d.getFullYear(); }
	function diaDeTrabalho(d, regime, feriados) {
		var w = d.getDay();
		if (w === 0 || (w === 6 && regime !== 'SEG-SAB')) return false;
		return !feriados[fmtBr(d)];
	}
	function diaInventario(hoje, regime, feriados) {
		var h = new Date(hoje.getFullYear(), hoje.getMonth(), hoje.getDate());
		if (!diaDeTrabalho(h, regime, feriados)) return null;
		var p = new Date(h.getTime()); p.setDate(p.getDate() - 1);
		for (var i = 0; i < 31 && !diaDeTrabalho(p, regime, feriados); i++) p.setDate(p.getDate() - 1);
		return { dtCopia: fmtBr(p), dtCont: fmtBr(h), inicio: fmtBr(p) };
	}
	function carregaPrefsDia() {
		return consulta(SQL_PREFS, [pS(PREFS.empresas), pS(PREFS.regime), pS(PREFS.feriados)]).then(function (rows) {
			var v = {};
			rows.forEach(function (r) { v[txt(r.CHAVE)] = txt(r.TEXTO); });
			dia.empresas = (v[PREFS.empresas] || '').split(/[,;\s]+/).filter(function (x) { return /^\d+$/.test(x); });
			dia.regime = String(v[PREFS.regime] || '').toUpperCase() === 'SEG-SAB' ? 'SEG-SAB' : 'SEG-SEX';
			dia.feriados = {};
			(v[PREFS.feriados] || '').split(/[,;\s]+/).forEach(function (x) { if (/^\d\d\/\d\d\/\d{4}$/.test(x)) dia.feriados[x] = true; });
			dia.prefsOk = Object.prototype.hasOwnProperty.call(v, PREFS.empresas);
			dia.atual = diaInventario(new Date(), dia.regime, dia.feriados);
			dia.erro = '';
		}, function (e) {
			// sem acesso à TSIPAR: a tela funciona como antes (cópia mais recente), sem a faixa do dia
			dia.erro = e.message || String(e);
			log('falha ao ler as preferências do inventário diário', dia.erro);
		});
	}
	/* Faixa do dia: situação da cópia esperada em cada empresa da preferência (gerada pelo job ou não) e quantos
	   produtos já foram contados hoje. Clique numa empresa abre o inventário dela. */
	function renderDia() {
		var el = $('diaInv');
		if (dia.erro) { el.style.display = ''; el.className = 'dia-inv alerta-dia'; el.innerHTML = 'Não foi possível ler as preferências do inventário diário (TSIPAR): ' + esc(dia.erro); return Promise.resolve(); }
		if (!dia.prefsOk) { el.style.display = ''; el.className = 'dia-inv alerta-dia'; el.innerHTML = 'Preferência <b>' + PREFS.empresas + '</b> não encontrada: rode o script das preferências do inventário diário.'; return Promise.resolve(); }
		var hoje = new Date(), rotHoje = DIAS_SEM[hoje.getDay()] + ' ' + fmtBr(hoje);
		if (!dia.atual) {
			el.style.display = ''; el.className = 'dia-inv folga';
			el.innerHTML = '<b>Hoje (' + rotHoje + ') não há inventário diário</b>: ' + (dia.feriados[fmtBr(hoje)] ? 'feriado na agenda' : 'fora dos dias de trabalho (' + (dia.regime === 'SEG-SAB' ? 'segunda a sábado' : 'segunda a sexta') + ')')
				+ '. Sem cópia, sem contagem e sem trava.';
			return Promise.resolve();
		}
		if (!dia.empresas.length) {
			el.style.display = ''; el.className = 'dia-inv alerta-dia';
			el.innerHTML = 'Nenhuma empresa na preferência <b>' + PREFS.empresas + '</b>: o job não gera cópias.';
			return Promise.resolve();
		}
		var a = dia.atual, marcas = dia.empresas.map(function () { return '?'; }).join(', ');
		var sqlCop = "SELECT CODEMP, COUNT(1) AS LINHAS, COUNT(DISTINCT CODPROD) AS PRODUTOS FROM TGFCTE WHERE SEQUENCIA = 1 "
			+ " AND DTCONTAGEM = TO_DATE(?, 'DD/MM/YYYY') AND CODEMP IN (" + marcas + ") GROUP BY CODEMP";
		var sqlCont = "SELECT CODEMP, COUNT(DISTINCT CODPROD) AS CONTADOS FROM TGFCTE WHERE SEQUENCIA > 1 "
			+ " AND DTCONTAGEM = TO_DATE(?, 'DD/MM/YYYY') AND CODEMP IN (" + marcas + ") GROUP BY CODEMP";
		var ps = function (d) { return [pS(d)].concat(dia.empresas.map(function (e) { return pI(e); })); };
		return Promise.all([consulta(sqlCop, ps(a.dtCopia)), consulta(sqlCont, ps(a.dtCont)), consulta(SQL_EMP)]).then(function (r) {
			var cop = {}, cont = {}, nomes = {};
			r[0].forEach(function (x) { cop[txt(x.CODEMP)] = x; });
			r[1].forEach(function (x) { cont[txt(x.CODEMP)] = num(x.CONTADOS) || 0; });
			r[2].forEach(function (x) { nomes[txt(x.CODEMP)] = txt(x.NOMEFANTASIA); });
			var faltam = dia.empresas.filter(function (e) { return !cop[e]; });
			el.style.display = ''; el.className = 'dia-inv' + (faltam.length ? ' alerta-dia' : '');
			el.innerHTML = '<span class="dia-tit">Contagem de hoje (' + esc(rotHoje) + ')<small>cópia de ' + esc(a.dtCopia) + '</small></span>'
				+ dia.empresas.map(function (e) {
					var c = cop[e], n = c ? num(c.PRODUTOS) || 0 : 0, k = cont[e] || 0;
					var cls = !c ? 'falta' : k >= n ? 'ok' : 'pend';
					var tit = !c ? 'A cópia de ' + a.dtCopia + ' não foi gerada para a empresa ' + e + ' (job não rodou, falhou ou não houve movimentação)'
						: n + ' produto(s) / ' + txt(c.LINHAS) + ' item(ns) na cópia; ' + k + ' produto(s) já contado(s) hoje. Clique para abrir.';
					return '<button type="button" class="dia-emp ' + cls + '" data-emp="' + esc(e) + '" title="' + esc(tit) + '">'
						+ '<b>' + esc(e) + '</b> ' + esc(nomes[e] || '') + ' &middot; '
						+ (!c ? 'cópia não gerada' : k + '/' + n + ' contados') + '</button>';
				}).join('');
		}, function (e) {
			el.style.display = ''; el.className = 'dia-inv alerta-dia';
			el.innerHTML = 'Não foi possível consultar as cópias do dia: ' + esc(e.message || String(e));
		});
	}
	// abre o inventário do dia de uma empresa (faixa do dia)
	function abrirDoDia(emp) {
		if (!exigeSemPendencia('abrir outro inventário')) return;
		$('selEmp').value = emp;
		carregaCopias().then(function () {
			if (dia.atual && $('selCopia').value === dia.atual.dtCopia) abrir();
			else aviso('A cópia de ' + esc(dia.atual ? dia.atual.dtCopia : '') + ' da empresa ' + esc(emp) + ' não existe.');
		});
	}

	/* ---------- AGENDA (dias de trabalho e feriados; botão salvarAgendaInventario grava nas preferências) ---------- */
	var MESES = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro'];
	function modalAgenda() {
		var ano = new Date().getFullYear(), regime = dia.regime, fer = {};
		Object.keys(dia.feriados).forEach(function (k) { fer[k] = true; });
		var hoje = fmtBr(new Date());
		function mes(m) {
			var d1 = new Date(ano, m, 1), dias = new Date(ano, m + 1, 0).getDate(), h = '';
			for (var b = 0; b < d1.getDay(); b++) h += '<span></span>';
			for (var d = 1; d <= dias; d++) {
				var dt = new Date(ano, m, d), s = fmtBr(dt), w = dt.getDay();
				var folga = w === 0 || (w === 6 && regime !== 'SEG-SAB');
				h += '<button type="button" data-d="' + s + '" class="' + (fer[s] ? 'fer' : folga ? 'folga' : '') + (s === hoje ? ' hoje' : '') + '"'
					+ ' title="' + s + (fer[s] ? ' - feriado (clique para tirar)' : folga ? ' - sem trabalho pelo regime' : ' - clique para marcar feriado') + '">' + d + '</button>';
			}
			return '<div class="ag-mes"><div class="ag-nome">' + MESES[m] + '</div><div class="ag-sem"><span>D</span><span>S</span><span>T</span><span>Q</span><span>Q</span><span>S</span><span>S</span></div><div class="ag-dias">' + h + '</div></div>';
		}
		function desenha(corpo) {
			var n = Object.keys(fer).filter(function (k) { return dataBr(k).getFullYear() === ano; }).length;
			corpo.querySelector('#agAno').textContent = ano;
			corpo.querySelector('#agTot').textContent = n + ' feriado(s) em ' + ano;
			corpo.querySelector('#agGrade').innerHTML = MESES.map(function (x, m) { return mes(m); }).join('');
			var ex = diaInventario(new Date(), regime, fer);
			corpo.querySelector('#agHoje').innerHTML = ex ? 'Com esta agenda, hoje: cópia de <b>' + ex.dtCopia + '</b>, contagem <b>' + ex.dtCont + '</b>.'
				: 'Com esta agenda, hoje não há inventário diário.';
		}
		abreModal({
			titulo: 'Agenda do inventário diário', tamanho: 'larga',
			corpo: '<div class="ag-topo"><label class="campo"><span>Dias de trabalho</span><select id="agRegime">'
				+ '<option value="SEG-SEX"' + (regime === 'SEG-SEX' ? ' selected' : '') + '>Segunda a sexta</option>'
				+ '<option value="SEG-SAB"' + (regime === 'SEG-SAB' ? ' selected' : '') + '>Segunda a sábado</option></select></label>'
				+ '<span class="espaco"></span><button type="button" class="btn" id="agAnt" title="Ano anterior">&lsaquo;</button>'
				+ '<b id="agAno" class="ag-ano"></b><button type="button" class="btn" id="agProx" title="Próximo ano">&rsaquo;</button></div>'
				+ '<div class="ag-leg"><span class="fer">feriado</span><span class="folga">sem trabalho</span><span class="hoje">hoje</span>'
				+ '<span class="muted" id="agTot"></span></div>'
				+ '<div class="ag-grade" id="agGrade"></div>'
				+ '<div class="muted" id="agHoje" style="margin-top:6px"></div>'
				+ '<div class="muted">Dia sem trabalho ou feriado: o job não gera cópia, não envia e-mail e a trava não bloqueia. A cópia leva a data do '
				+ 'último dia de trabalho e reúne o movimento dele e dos dias sem trabalho seguintes (ex.: na segunda, sexta a domingo).</div>',
			aoAbrir: function (corpo) {
				desenha(corpo);
				corpo.querySelector('#agRegime').addEventListener('change', function () { regime = this.value; desenha(corpo); });
				corpo.querySelector('#agAnt').addEventListener('click', function () { ano--; desenha(corpo); });
				corpo.querySelector('#agProx').addEventListener('click', function () { ano++; desenha(corpo); });
				corpo.querySelector('#agGrade').addEventListener('click', function (ev) {
					var b = ev.target.closest ? ev.target.closest('button[data-d]') : null;
					if (!b) return;
					var d = b.getAttribute('data-d');
					if (fer[d]) delete fer[d]; else fer[d] = true;
					desenha(corpo);
				});
			},
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: 'Gravar agenda', classe: 'prim', icone: 'salvar',
				acao: function () {
					var lista = Object.keys(fer).sort(function (a, b) { return dataBr(a) - dataBr(b); }).join(',');
					return chamaAcao('agenda', 'Salvar agenda', [{ n: 'REGIME', t: 'S', v: regime }, { n: 'FERIADOS', t: 'S', v: lista }])
						.then(function (msg) {
							return carregaPrefsDia().then(renderDia).then(function () { aviso(htmlMsg(msg), 'info'); });
						});
				}
			}]
		});
	}

	/* ---------- CARGA DO INVENTÁRIO --------------------------------------------------- */
	function abrir() {
		var emp = $('selEmp').value, copia = $('selCopia').value, dtCont = $('selDtCont').value || copia;
		if (!emp || !copia) { aviso('Escolha a empresa e a cópia de estoque.'); return; }
		var segue = function () {
			estado.emp = emp;
			estado.nomeEmp = ($('selEmp').selectedOptions[0] || {}).textContent || emp;
			estado.copia = copia;
			estado.dtCont = dtCont;
			limpaPendencias(); estado.sel = {};
			estado.ativa = 0;
			estado.planejadas = lePlanejadas();
			estado.conf = { a: 0, b: 0, segue: true };
			gravaPref({ emp: emp, copia: copia, dtCont: dtCont });
			carregar();
		};
		if (qtdPend()) {
			confirma('Quantidades não gravadas', 'Há ' + qtdPend() + ' quantidade(s) não gravada(s). Abrir outro inventário descarta essas quantidades.', 'Descartar e abrir', 'perigo')
				.then(function (ok) { if (ok) segue(); });
		} else segue();
	}
	// recarrega a cópia e as contagens; mantém a contagem em digitação, o filtro e os itens marcados.
	// msgOk: retorno da ação que acabou de gravar (mostrado depois da carga)
	function carregar(focoChave, msgOk) {
		aviso(null);
		ocupado(true, 'Consultando a cópia e as contagens...');
		return consulta(SQL_SEQS, [pI(estado.emp), pS(estado.dtCont)]).then(function (rows) {
			estado.seqs = rows.map(function (r) { return parseInt(num(r.SEQUENCIA), 10); }).filter(function (s) { return s > 1; });
			estado.final = 0;
			estado.finalTipo = '';
			rows.forEach(function (r) {
				var f = txt(r.FINAL), c = parseInt(num(r.SEQUENCIA), 10) - 1;
				if ((f === 'S' || f === 'M') && c > estado.final) { estado.final = c; estado.finalTipo = f; }
			});
			return consulta(sqlPrincipal(estado.seqs), [pI(estado.emp), pS(estado.copia), pI(estado.emp), pS(estado.dtCont), pI(estado.emp)]);
		}).then(function (rows) {
			estado.itens = rows.map(function (r, i) {
				var dec = num(r.DECQTD);
				var it = {
					i: i,
					codLocal: txt(r.CODLOCAL), codProd: txt(r.CODPROD), codParc: txt(r.CODPARC) || '0',
					controle: r.CONTROLE === null || r.CONTROLE === undefined || String(r.CONTROLE).trim() === '' ? ' ' : String(r.CONTROLE),
					descr: txt(r.DESCRPROD), ref: txt(r.REFERENCIA), codVol: txt(r.CODVOL),
					dec: dec === null ? DEC_PADRAO : Math.max(0, Math.min(6, dec)),
					codGrupo: txt(r.CODGRUPOPROD), grupo: txt(r.DESCRGRUPOPROD),
					descrLocal: txt(r.DESCRLOCAL), nomeParc: txt(r.NOMEPARC),
					naCopia: num(r.NACOPIA) === 1, copia: num(r.QCOPIA), q: {}, estoque: num(r.ESTATUAL) || 0,
					tipo: txt(r.TIPO) || 'P', parcConsig: num(r.CODPARCCONSIG) || 0
				};
				estado.seqs.forEach(function (s) { it.q[s] = num(r['Q' + s]); });
				it.k = chaveItem(it);
				it.busca = semAcento([it.codProd, it.descr, it.ref, it.controle, it.codGrupo, it.grupo, it.descrLocal, textoTipo(it)].join(' '));
				return it;
			});
			estado.porChave = {};
			estado.itens.forEach(function (it) { estado.porChave[it.k] = it; });
			Object.keys(estado.sel).forEach(function (k) { if (!estado.porChave[k]) delete estado.sel[k]; });
			Object.keys(estado.pend).forEach(function (k) { if (!estado.porChave[k]) { delete estado.pend[k]; delete estado.erros[k]; } });
			estado.temParc = estado.itens.some(function (it) { return it.codParc !== '0'; });

			// contagem em digitação: mantém a escolhida (se ainda existir a coluna); na 1ª carga, a última gravada
			// (sem contagem: a 1ª). Com contagem final: só consulta, sem contagens novas; abre na final.
			var gravadas = contagensGravadas();
			if (estado.planejadas <= maiorGravada()) gravaPlanejadas(0);
			var cols = contagens();
			if (estado.final) { if (gravadas.indexOf(estado.ativa) < 0) estado.ativa = estado.final; }
			else if (!estado.ativa || cols.indexOf(estado.ativa) < 0) estado.ativa = gravadas.length ? gravadas[gravadas.length - 1] : 1;
			ajustaConfronto();

			estado.carregado = true;
			ocupado(false);
			render();
			if (msgOk) aviso(msgOk, 'info');
			if (focoChave) focaItem(focoChave);
		}).catch(function (e) {
			ocupado(false);
			aviso((msgOk ? msgOk + '<br><br>' : '') + '<b>Não foi possível carregar o inventário:</b><br>' + htmlMsg(e.message || String(e)));
		});
	}

	/* ---------- CONFRONTO (coluna Diferença = B - A) ------------------------------------- */
	function ajustaConfronto() {
		var validos = [0].concat(contagens());
		if (estado.conf.segue || validos.indexOf(estado.conf.b) < 0) { estado.conf.b = estado.ativa; estado.conf.segue = true; }
		if (validos.indexOf(estado.conf.a) < 0) estado.conf.a = 0;
	}
	function renderConfronto() {
		var ops = [0].concat(contagens());
		var html = function (sel) {
			return ops.map(function (x) {
				return '<option value="' + x + '"' + (x === sel ? ' selected' : '') + '>' + nomeLado(x) + (x && x === estado.final ? ' (final)' : '') + '</option>';
			}).join('');
		};
		$('confA').innerHTML = html(estado.conf.a);
		$('confB').innerHTML = html(estado.conf.b);
		$('confPainel').style.visibility = estado.carregado ? 'visible' : 'hidden';
	}

	/* ---------- GRADE ------------------------------------------------------------------- */
	function visiveis() {
		var b = semAcento(estado.busca);
		return estado.itens.filter(function (it) {
			if (b && it.busca.indexOf(b) < 0) return false;
			if (estado.naoCont && contadoNaAtiva(it)) return false;
			if (estado.comDiv) { var d = diferenca(it); if (d === null || d === 0) return false; }
			return true;
		});
	}
	function render() {
		renderSegs();
		renderConfronto();
		renderHead();
		renderBody();
		atualizaBarra();
	}
	function renderSegs() {
		var gravadas = contagensGravadas();
		$('segCont').innerHTML = contagens().map(function (c) {
			var nova = gravadas.indexOf(c) < 0, ehFinal = c === estado.final;
			return '<button type="button" data-c="' + c + '" class="' + (c === estado.ativa ? 'on' : '') + (nova ? ' nova' : '') + (ehFinal ? ' final' : '') + '"'
				+ ' title="' + (nova ? 'Contagem nova: é criada ao salvar a primeira quantidade'
					: ehFinal ? 'Contagem final: é a usada pelo Ajuste de Estoque'
					: (estado.final ? 'Ver a ' : 'Digitar na ') + ord(c) + ' contagem') + '">'
				+ ord(c) + ' contagem' + (nova ? ' (nova)' : '') + (ehFinal ? ' &middot; FINAL' : '') + '</button>';
		}).join('');
		$('btnNova').style.display = estado.carregado && !estado.final ? '' : 'none';
	}

	/* + CONTAGENS: abre N contagens novas de uma vez (colunas na grade); cada uma passa a existir na TGFCTE com a 1ª
	   quantidade salva. Também remove as contagens abertas que ficaram vazias. */
	var MAX_CONTAGENS_NOVAS = 10; // mesmo limite do gravarContagemItens / incluirItemInventario
	function modalContagens() {
		if (estado.final) return;
		if (!exigeSemPendencia('abrir contagens')) return;
		var ultimaCol = contagens().slice(-1)[0], ultimaGrav = maiorGravada();
		var vazias = contagens().filter(function (c) { return c > ultimaGrav; });
		var livres = MAX_CONTAGENS_NOVAS - (ultimaCol - ultimaGrav);
		abreModal({
			titulo: 'Contagens',
			corpo: 'Contagens gravadas: <b>' + (ultimaGrav ? contagensGravadas().map(ord).join(', ') : 'nenhuma') + '</b>.'
				+ (vazias.length ? '<br>Abertas e ainda sem quantidade: <b>' + vazias.map(ord).join(', ') + '</b>.' : '')
				+ '<div class="linha2" style="margin-top:10px;align-items:flex-end">'
				+ '<label class="campo"><span>Quantas contagens novas abrir? (1 a ' + Math.max(livres, 0) + ')</span>'
				+ '<input type="text" id="qtdNovas" value="1" inputmode="numeric" autocomplete="off"' + (livres > 0 ? '' : ' disabled') + '></label>'
				+ '</div>'
				+ '<div class="muted" style="margin-top:6px">As colunas aparecem na grade na hora. Cada contagem só é gravada no sistema com a primeira '
				+ 'quantidade salva; até lá, fica aberta só neste navegador. Item sem quantidade numa contagem vale a anterior.</div>',
			botoes: [{ rotulo: 'Cancelar' }].concat(vazias.length && !(vazias.length === 1 && vazias[0] === 1) ? [{
				rotulo: 'Remover as vazias', acao: function () {
					gravaPlanejadas(0);
					if (contagens().indexOf(estado.ativa) < 0) estado.ativa = maiorGravada() || 1;
					if (estado.conf.segue || contagens().indexOf(estado.conf.b) < 0) estado.conf.b = estado.ativa;
					if (contagens().indexOf(estado.conf.a) < 0) estado.conf.a = 0;
					render();
				}
			}] : []).concat(livres > 0 ? [{
				rotulo: 'Abrir contagens', classe: 'prim', icone: 'mais',
				acao: function (corpo) {
					var n = parseInt(corpo.querySelector('#qtdNovas').value, 10);
					if (!(n >= 1 && n <= livres)) { erroModal('Informe de 1 a ' + livres + '.'); return false; }
					gravaPlanejadas(ultimaCol + n);
					estado.ativa = ultimaCol + 1;
					if (estado.conf.segue) estado.conf.b = estado.ativa;
					render();
				}
			}] : [])
		});
	}
	function classeConf(x) { return (estado.conf.a === x || estado.conf.b === x) ? ' conf' : ''; }

	/* TIPO / PARCEIRO: mesma classificação do Ajuste nativo (AjusteEstoqueHelper_queAjuste.sql, "MODELO"):
	   P com parceiro e produto não consignado = próprio em poder de terceiros; produto consignado com parceiro = consignado;
	   T = de terceiros; senão próprio. */
	function tipoEstoque(it) {
		var comParc = it.codParc !== '0';
		// mesmos nomes do Ajuste nativo ("Com Terceiros", "Consignado", "De Terceiros", "Próprio")
		if (it.tipo === 'P' && comParc && !it.parcConsig) return { rot: 'Com terceiros', cls: 'pt', expl: 'estoque próprio em poder do parceiro' };
		if (it.parcConsig && comParc) return { rot: 'Consignado', cls: 'cs', expl: 'produto consignado' };
		if (it.tipo === 'T') return { rot: 'De terceiros', cls: 'tc', expl: 'estoque do parceiro em poder da empresa' };
		return { rot: 'Próprio', cls: 'pr', expl: 'estoque próprio' };
	}
	function textoTipo(it) {
		var t = tipoEstoque(it);
		return t.rot + ' (' + t.expl + ')' + (it.codParc !== '0' ? ' / ' + it.codParc + (it.nomeParc ? ' - ' + it.nomeParc : '') : '');
	}
	function celulaTipo(it) {
		var t = tipoEstoque(it), parc = it.codParc !== '0' ? it.codParc + (it.nomeParc ? ' - ' + it.nomeParc : '') : '';
		return '<td class="tipo" title="' + esc(textoTipo(it)) + '"><span class="tp ' + t.cls + '">' + esc(t.rot) + '</span>'
			+ (parc ? ' <span class="parc">' + esc(parc) + '</span>' : '') + '</td>';
	}

	/* COLUNAS QUE CABEM NA TELA: numéricas, produto, unidade e controle com largura fixa; as de texto dividem o espaço que
	   sobra (por peso, com largura mínima) e cortam com "...". Recalculado ao desenhar a grade e ao redimensionar. */
	function colunasGrade() {
		var cols = [
			{ px: 28 }, { px: 58 }, { peso: 3.2, min: 150 }, { peso: 1.1, min: 70 }, { peso: 1.2, min: 70 }, { px: 36 },
			{ peso: 1.5, min: 90 }, { px: 124 }, { peso: 1.5, min: 90 }, { px: 90 }
		];
		contagens().forEach(function (c) { cols.push({ px: c === estado.ativa && !estado.final ? 104 : 92 }); });
		cols.push({ px: 96 });
		return cols;
	}
	function ajustaColunas() {
		var cg = $('gridCols');
		if (!cg || !estado.carregado) return;
		// folga de 1px por coluna (arredondamento do navegador no table-layout fixo) para não aparecer barra horizontal à toa
		var cols = colunasGrade(), larg = $('gridScroll').clientWidth - cols.length - 2;
		var fixo = 0, pesos = 0, minimo = 0;
		cols.forEach(function (c) { if (c.px) fixo += c.px; else { pesos += c.peso; minimo += c.min; } });
		var sobra = Math.max(larg - fixo, minimo);
		var html = cols.map(function (c) {
			var w = c.px || Math.max(c.min, Math.floor(sobra * c.peso / pesos));
			c.w = w;
			return '<col style="width:' + w + 'px">';
		}).join('');
		cg.innerHTML = html;
		var total = cols.reduce(function (s, c) { return s + c.w; }, 0);
		// cabe na tela: 100%; não cabe (muitas contagens / tela estreita): largura somada e barra horizontal
		$('grid').style.width = total <= larg ? '100%' : total + 'px';
	}

	function renderHead() {
		if (!estado.carregado) { $('gridHead').innerHTML = ''; $('gridCols').innerHTML = ''; return; }
		var h = '<th class="sel"><input type="checkbox" id="chkTodos" title="Marcar / desmarcar os itens exibidos"></th>'
			+ '<th class="n">Produto</th><th>Descrição</th><th>Referência</th><th>Grupo</th><th>Un.</th><th>Local</th>'
			+ '<th title="Controle (lote). Editável nos itens com contagem: altera o controle em todas as contagens (a cópia não muda)">Controle</th>'
			+ '<th title="Tipo de estoque (como no Ajuste de Estoque): próprio, próprio em poder de terceiros, de terceiros ou consignado; e o parceiro, quando houver">Tipo / Parceiro</th>'
			+ '<th class="n' + classeConf(0) + '" title="Quantidade da cópia de estoque (sistema)">Cópia</th>';
		contagens().forEach(function (c) {
			var ehFinal = c === estado.final;
			var tit = ehFinal ? 'Contagem final (usada pelo Ajuste de Estoque)'
				: c === estado.ativa ? (estado.final ? 'Contagem selecionada' : 'Contagem em digitação')
				: (estado.final ? 'Clique para selecionar esta contagem' : 'Clique para digitar nesta contagem');
			h += '<th class="n cont' + (c === estado.ativa ? ' ativa' : '') + (ehFinal ? ' final' : '') + classeConf(c) + '" data-c="' + c + '" title="' + tit + '">'
				+ ord(c) + ' contagem' + (ehFinal ? ' &middot; FINAL' : '') + (ehNova(c) ? ' <span class="th-nova">(nova)</span>' : '') + '</th>';
		});
		h += '<th class="n dif-th" title="' + esc(nomeLado(estado.conf.b) + ' menos ' + nomeLado(estado.conf.a)) + '">Diferença'
			+ '<small>' + esc(nomeLado(estado.conf.b, true) + ' \u2212 ' + nomeLado(estado.conf.a, true)) + '</small></th>';
		$('gridHead').innerHTML = h;
		ajustaColunas();
	}
	function celulaCont(it, c) {
		var q = it.q[c + 1];
		if (c === estado.ativa && !estado.final) {
			var p = temPend(it);
			var valor = p ? estado.pend[it.k] : fin(q, it.dec);
			var ant = efetivo(it, c - 1, false);
			var ph = ant ? fin(ant.v, it.dec) : '';
			var tit = estado.erros[it.k] ? estado.erros[it.k] : (ant ? 'Sem quantidade nesta contagem vale a ' + ord(ant.c) + ': ' + fq(ant.v, it.dec) : '');
			return '<td class="n ativa' + classeConf(c) + '"><input type="text" class="q' + (p ? ' pend' : '') + (estado.erros[it.k] ? ' erro' : '') + '" inputmode="decimal" autocomplete="off"'
				+ ' value="' + esc(valor) + '" placeholder="' + esc(ph) + '"' + (tit ? ' title="' + esc(tit) + '"' : '') + '></td>';
		}
		var cls = 'n' + (c === estado.ativa ? ' ativa' : '') + (c === estado.final ? ' final' : '') + classeConf(c);
		if (q !== null && q !== undefined) return '<td class="' + cls + '">' + fq(q, it.dec) + '</td>';
		var e = efetivo(it, c, false);
		if (e) return '<td class="' + cls + '"><span class="herdada" title="Não contado na ' + ord(c) + '; vale a ' + ord(e.c) + '">' + fq(e.v, it.dec) + '</span></td>';
		return '<td class="' + cls + '"><span class="nc">&ndash;</span></td>';
	}
	function celulaDif(it) {
		var d = diferenca(it);
		if (d === null) return '<td class="n dif"></td>';
		return '<td class="n dif' + (d < 0 ? ' neg' : d > 0 ? ' pos' : '') + '">' + (d > 0 ? '+' : '') + fq(d, it.dec) + '</td>';
	}
	function linha(it) {
		var h = '<tr data-i="' + it.i + '" class="' + (estado.sel[it.k] ? 'marcada' : '') + '">'
			+ '<td class="sel"><input type="checkbox" class="chk-it"' + (estado.sel[it.k] ? ' checked' : '') + '></td>'
			+ '<td class="n">' + esc(it.codProd) + '</td>'
			+ '<td class="desc" title="' + esc(it.descr) + '">' + esc(it.descr) + (it.naCopia ? '' : '<span class="tag novo" title="Produto incluído na contagem (não estava na cópia)">NOVO</span>') + '</td>'
			+ '<td class="ref" title="' + esc(it.ref) + '">' + esc(it.ref) + '</td>'
			+ '<td class="grupo" title="' + esc(it.codGrupo + (it.grupo ? ' - ' + it.grupo : '')) + '">' + esc(it.grupo) + '</td>'
			+ '<td>' + esc(it.codVol) + '</td>'
			+ '<td class="local" title="' + esc(it.codLocal + (it.descrLocal ? ' - ' + it.descrLocal : '')) + '"><span class="cod">' + esc(it.codLocal) + '</span>' + (it.descrLocal ? ' - ' + esc(it.descrLocal) : '') + '</td>'
			+ celulaControle(it)
			+ celulaTipo(it)
			+ '<td class="n' + classeConf(0) + '">' + (it.naCopia ? fq(it.copia === null ? 0 : it.copia, it.dec) : '<span class="nc">&ndash;</span>') + '</td>';
		contagens().forEach(function (c) { h += celulaCont(it, c); });
		return h + celulaDif(it) + '</tr>';
	}
	var linhasVisiveis = [];
	function renderBody() {
		if (!estado.carregado) { $('gridBody').innerHTML = ''; $('gridVazio').style.display = ''; return; }
		linhasVisiveis = visiveis();
		$('gridBody').innerHTML = linhasVisiveis.map(linha).join('');
		var vazio = $('gridVazio');
		if (!estado.itens.length) { vazio.innerHTML = 'Nenhum item na cópia nem nas contagens.'; vazio.style.display = ''; }
		else if (!linhasVisiveis.length) { vazio.innerHTML = 'Nenhum item para o filtro.'; vazio.style.display = ''; }
		else vazio.style.display = 'none';
		var todos = $('chkTodos');
		if (todos) todos.checked = linhasVisiveis.length > 0 && linhasVisiveis.every(function (it) { return estado.sel[it.k]; });
	}
	function atualizaBarra() {
		var np = qtdPend(), ns = Object.keys(estado.sel).length, car = estado.carregado;
		$('btnSalvar').disabled = !car || !np;
		$('btnSalvar').innerHTML = icone('salvar') + 'Salvar' + (np ? '<span class="qtd">' + np + '</span>' : '');
		$('btnDesfazer').disabled = !np;
		$('btnRemover').disabled = !ns;
		$('btnRemover').innerHTML = icone('lixo') + 'Remover do inventário' + (ns ? '<span class="qtd">' + ns + '</span>' : '');
		$('btnExcel').disabled = !car;
		// com contagem final o inventário não recebe quantidades nem produtos novos; o ajuste exige a final
		$('btnIncluir').disabled = !car || !!estado.final;
		$('btnFinal').disabled = !car || !!estado.final;
		$('btnDesfazerFinal').disabled = !car || !estado.final;
		$('btnDesfazerFinal').title = !estado.final ? 'O inventário não tem contagem final'
			: estado.finalTipo === 'S' ? 'Exclui a ' + ord(estado.final) + ' contagem (a contagem final) e libera o inventário'
			: 'Retira a marca de final da ' + ord(estado.final) + ' contagem (marca antiga "M"; não é excluída) e libera o inventário';
		$('btnAjuste').disabled = !car || !estado.final;
		$('btnFinal').title = estado.final ? 'A contagem final já foi gerada (' + ord(estado.final) + ' contagem)' : 'Define qual contagem vale para o Ajuste de Estoque';
		$('btnIncluir').title = estado.final ? 'Inventário com contagem final: não recebe produtos novos' : 'Inclui um produto que não está na cópia';
		$('btnAjuste').title = estado.final ? 'Gera zero para os itens não contados e lança as notas de entrada (sobras) e saída (faltas): cópia x ' + ord(estado.final) + ' contagem'
			: 'Gere a contagem final antes do ajuste';
		if (!car) { $('rodape').innerHTML = ''; $('gridSub').textContent = ''; return; }
		var contados = estado.itens.filter(contadoNaAtiva).length;
		var divs = estado.itens.filter(function (it) { var d = diferenca(it); return d !== null && d !== 0; }).length;
		$('gridSub').innerHTML = estado.final
			? '<span class="selo-final">Contagem final: ' + ord(estado.final) + '</span> Somente consulta. Próximo passo: <b>Gerar ajuste de estoque</b>.'
			: 'Digitando a ' + ord(estado.ativa) + ' contagem';
		$('rodape').innerHTML = '<span>Itens: <b>' + estado.itens.length + '</b></span>'
			+ '<span>Exibidos: <b>' + linhasVisiveis.length + '</b></span>'
			+ '<span>Contados na ' + ord(estado.ativa) + ': <b>' + contados + '</b></span>'
			+ '<span>Não contados: <b>' + (estado.itens.length - contados) + '</b></span>'
			+ '<span>Com divergência (' + esc(nomeLado(estado.conf.a) + ' x ' + nomeLado(estado.conf.b)) + '): <b>' + divs + '</b></span>'
			+ (np ? '<span>Não gravados: <b>' + np + '</b></span>' : '')
			+ (ns ? '<span>Marcados: <b>' + ns + '</b></span>' : '')
			+ htmlTotais();
	}
	/* TOTAIS DO RODAPÉ (itens exibidos, com filtros e pesquisa): Total Estoque = estoque atual (TGFEST); Total Cópia;
	   Total Contagens = uma soma por contagem, com o valor que vale na coluna (item não contado vale a anterior, como
	   na grade; na contagem em digitação, inclui o que ainda não foi gravado). Soma de quantidades em unidades diferentes:
	   use a pesquisa/filtros para totalizar um grupo ou produto. */
	function totais(itens) {
		var conts = contagens(), t = { est: 0, copia: 0, dec: 0, cont: {} };
		conts.forEach(function (c) { t.cont[c] = { v: 0, n: 0 }; });
		itens.forEach(function (it) {
			if (it.dec > t.dec) t.dec = it.dec;
			t.est += it.estoque || 0;
			if (it.naCopia && it.copia !== null) t.copia += it.copia;
			conts.forEach(function (c) {
				var e = efetivo(it, c, true);
				if (e) { t.cont[c].v += e.v; t.cont[c].n++; }
			});
		});
		t.est = arred(t.est, t.dec); t.copia = arred(t.copia, t.dec);
		conts.forEach(function (c) { t.cont[c].v = arred(t.cont[c].v, t.dec); });
		return t;
	}
	function htmlTotais() {
		var t = totais(linhasVisiveis), d = t.dec;
		var tot = function (cls, rot, v, tit, extra) {
			return '<span class="tot ' + cls + '" title="' + esc(tit) + '">' + rot + ': <b>' + fq(v, d) + '</b>' + (extra || '') + '</span>';
		};
		var h = '<span class="totais">'
			+ tot('est', 'Total Estoque', t.est, 'Estoque atual (TGFEST) dos ' + linhasVisiveis.length + ' item(ns) exibido(s)')
			+ tot('cop', 'Total Cópia', t.copia, 'Quantidade da cópia de ' + estado.copia + ' dos itens exibidos');
		var conts = contagens();
		h += '<span class="tot cont" title="Soma do que vale em cada contagem (item não contado vale a anterior), itens exibidos">Total Contagens:'
			+ conts.map(function (c) {
				return ' <span class="' + (c === estado.ativa ? 'ativa' : '') + '" title="' + esc(ord(c) + ' contagem: ' + t.cont[c].n + ' item(ns) com quantidade'
					+ (c === estado.ativa && qtdPend() ? '; inclui o que ainda não foi gravado' : '')) + '">'
					+ (conts.length > 1 ? '<span class="cs">' + ord(c) + '</span> ' : '') + '<b>' + fq(t.cont[c].v, d) + '</b></span>';
			}).join(' <span class="cs">&middot;</span>') + '</span>';
		return h + '</span>';
	}
	function trDoItem(k) {
		var it = estado.porChave[k];
		return it ? $('gridBody').querySelector('tr[data-i="' + it.i + '"]') : null;
	}
	function focaItem(k) {
		var tr = trDoItem(k);
		if (!tr) return;
		tr.scrollIntoView({ block: 'center' });
		var inp = tr.querySelector('input.q');
		if (inp) { inp.focus(); inp.select(); }
	}

	/* ---------- DIGITAÇÃO --------------------------------------------------------------- */
	function digitou(inp) {
		var tr = inp.closest('tr'), it = estado.itens[Number(tr.getAttribute('data-i'))];
		if (!it) return;
		var v = inp.value.trim(), rec = it.q[estado.ativa + 1];
		var temRec = rec !== null && rec !== undefined;
		delete estado.erros[it.k];
		if (v === '') {
			if (temRec) estado.pend[it.k] = ''; else delete estado.pend[it.k];
		} else {
			var n = lerNum(v);
			if (isNaN(n) || n < 0) { estado.erros[it.k] = 'Quantidade inválida'; estado.pend[it.k] = v; }
			else if (casasDigitadas(v) > it.dec) { estado.erros[it.k] = 'O produto aceita no máximo ' + it.dec + ' casa(s) decimal(is)'; estado.pend[it.k] = v; }
			else if (temRec && Math.abs(n - rec) < 1e-9) delete estado.pend[it.k];
			else estado.pend[it.k] = v;
		}
		inp.classList.toggle('pend', temPend(it));
		inp.classList.toggle('erro', !!estado.erros[it.k]);
		if (estado.erros[it.k]) inp.title = estado.erros[it.k];
		var td = tr.querySelector('td.dif');
		if (td) td.outerHTML = celulaDif(it);
		atualizaBarra();
	}
	// controle (lote): editável nos itens com contagem; vale para todas as contagens do item (a cópia não muda)
	function celulaControle(it) {
		var atual = it.controle.trim();
		if (!temContagem(it)) {
			return '<td class="ctl"><span title="Item sem contagem: informe a quantidade antes de alterar o controle">' + esc(atual) + '</span></td>';
		}
		var p = Object.prototype.hasOwnProperty.call(estado.pendCtl, it.k);
		var erro = estado.errosCtl[it.k];
		return '<td class="ctl"><input type="text" class="cl' + (p ? ' pend' : '') + (erro ? ' erro' : '') + '" maxlength="17" autocomplete="off"'
			+ ' value="' + esc(p ? estado.pendCtl[it.k] : atual) + '" placeholder="sem controle"'
			+ ' title="' + esc(erro || ('Controle (lote) nas contagens' + (p ? '. Atual: ' + (atual || 'sem controle') : ''))) + '"></td>';
	}
	function digitouCtl(inp) {
		var tr = inp.closest('tr'), it = estado.itens[Number(tr.getAttribute('data-i'))];
		if (!it) return;
		var v = inp.value.trim();
		delete estado.errosCtl[it.k];
		if (v === it.controle.trim()) delete estado.pendCtl[it.k];
		else {
			estado.pendCtl[it.k] = v;
			if (/[|;]/.test(v)) estado.errosCtl[it.k] = 'O controle não pode ter "|" nem ";"';
			else if (v.length > 17) estado.errosCtl[it.k] = 'O controle tem no máximo 17 caracteres';
		}
		inp.classList.toggle('pend', Object.prototype.hasOwnProperty.call(estado.pendCtl, it.k));
		inp.classList.toggle('erro', !!estado.errosCtl[it.k]);
		if (estado.errosCtl[it.k]) inp.title = estado.errosCtl[it.k];
		atualizaBarra();
	}
	function moveFoco(inp, passo) {
		var todos = [].slice.call($('gridBody').querySelectorAll(inp.classList.contains('cl') ? 'input.cl' : 'input.q'));
		var i = todos.indexOf(inp) + passo;
		if (i >= 0 && i < todos.length) { todos[i].focus(); todos[i].select(); }
	}
	function trocaAtiva(c) {
		if (c === estado.ativa) return;
		if (!exigeSemPendencia('trocar de contagem')) return;
		estado.ativa = c;
		if (estado.conf.segue) estado.conf.b = c;
		render();
	}

	/* ---------- SALVAR ------------------------------------------------------------------ */
	function itemTexto(it, qtd) {
		if (/[|;]/.test(it.controle)) throw new Error('O controle "' + it.controle + '" do produto ' + it.codProd + ' tem "|" ou ";": grave pela tela nativa.');
		return [it.codLocal, it.codProd, it.controle, it.codParc].join('|') + (qtd === undefined ? '' : '|' + qtd);
	}
	function paramsInventario() {
		return [{ n: 'CODEMP', t: 'I', v: estado.emp }, { n: 'DTCOPIA', t: 'D', v: estado.copia }, { n: 'DTCONTAGEM', t: 'D', v: estado.dtCont }];
	}
	/* Salvar: 1º as quantidades da contagem em digitação (gravarContagemItens), 2º os controles alterados
	   (alterarControleContagem). As quantidades vão antes porque a troca de controle muda a chave do item. */
	function salvar() {
		if (!qtdPend()) return;
		var errs = Object.keys(estado.erros).map(function (k) { return { k: k, m: estado.erros[k] }; })
			.concat(Object.keys(estado.errosCtl).map(function (k) { return { k: k, m: estado.errosCtl[k] }; }));
		if (errs.length) {
			mensagem('Valor inválido', 'Corrija os campos marcados em vermelho:\n' + errs.slice(0, 5).map(function (x) {
				var it = estado.porChave[x.k]; return it.codProd + ' - ' + it.descr + ': ' + x.m;
			}).join('\n'));
			return;
		}
		var lstQtd, lstCtl, c = estado.ativa;
		try {
			lstQtd = Object.keys(estado.pend).map(function (k) {
				var raw = estado.pend[k], it = estado.porChave[k];
				return { k: k, t: itemTexto(it, raw === '' ? '' : numEnvio(arred(lerNum(raw), it.dec))) };
			});
			lstCtl = Object.keys(estado.pendCtl).map(function (k) { return { k: k, t: itemTexto(estado.porChave[k], estado.pendCtl[k]) }; });
		} catch (e) { mensagem('Não foi possível salvar', e.message); return; }
		var msgs = [];
		var etapaQtd = function () {
			if (!lstQtd.length) return Promise.resolve();
			ocupado(true, 'Gravando a ' + ord(c) + ' contagem...');
			return emLotes(lstQtd, function (lote) {
				return chamaAcao('gravar', 'Gravar contagem', paramsInventario().concat([
					{ n: 'NROCONTAGEM', t: 'I', v: c },
					{ n: 'ITENS', t: 'S', v: lote.map(function (x) { return x.t; }).join(';') }
				]));
			}).then(function (r) { msgs = msgs.concat(r.msgs); estado.pend = {}; estado.erros = {}; }, function (e) {
				(e.feitos || []).forEach(function (x) { delete estado.pend[x.k]; });
				e.etapa = 'quantidades';
				throw e;
			});
		};
		var etapaCtl = function () {
			if (!lstCtl.length) return Promise.resolve();
			ocupado(true, 'Alterando o controle de ' + lstCtl.length + ' item(ns)...');
			return emLotes(lstCtl, function (lote) {
				return chamaAcao('controle', 'Alterar controle', paramsInventario().concat([
					{ n: 'ITENS', t: 'S', v: lote.map(function (x) { return x.t; }).join(';') }
				]));
			}).then(function (r) { msgs = msgs.concat(r.msgs); estado.pendCtl = {}; estado.errosCtl = {}; }, function (e) {
				(e.feitos || []).forEach(function (x) { delete estado.pendCtl[x.k]; });
				e.etapa = 'controles';
				throw e;
			});
		};
		etapaQtd().then(etapaCtl).then(function () {
			ocupado(false);
			carregar(null, htmlMsg(msgs.join('\n')));
			renderDia(); // atualiza "contados" da faixa do dia
		}, function (e) {
			ocupado(false);
			mensagem('Erro ao gravar ' + (e.etapa || ''), (msgs.length ? msgs.join('\n') + '\n\n' : '')
				+ (e.feitos && e.feitos.length ? e.feitos.length + ' item(ns) desta etapa já foram gravados.\n\n' : '') + (e.message || String(e)));
			if (msgs.length || (e.feitos && e.feitos.length)) carregar();
		});
	}
	function desfazer() {
		confirma('Desfazer', 'Descartar as ' + qtdPend() + ' alteração(ões) ainda não gravada(s) (quantidades e controles)?', 'Descartar', 'perigo').then(function (ok) {
			if (!ok) return;
			limpaPendencias();
			render();
		});
	}

	/* ---------- ADICIONAR PRODUTO (incluirItemInventario) ------------------------------- */
	function modalIncluir() {
		if (!exigeSemPendencia('adicionar um produto')) return;
		if (estado.final) { mensagem('Contagem final', 'O inventário já tem a contagem final (' + ord(estado.final) + '): não recebe produtos novos.'); return; }
		var escolhido = null, tmr = null, seqBusca = 0;
		abreModal({
			titulo: 'Adicionar produto na ' + ord(estado.ativa) + ' contagem', tamanho: 'larga',
			corpo: '<div class="campo"><span>Produto <span class="obg">*</span> (código, descrição ou referência)</span>'
				+ '<input type="text" id="incBusca" autocomplete="off" placeholder="Digite e aguarde"></div>'
				+ '<div class="lista-prod" id="incLista"><div class="vz">Digite para pesquisar.</div></div>'
				+ '<div class="linha2" style="margin-top:8px">'
				+ '<label class="campo"><span>Local</span><input type="text" id="incLocal" value="0" autocomplete="off"><span class="muted" id="incLocalDesc"></span></label>'
				+ '<label class="campo"><span>Controle (lote)</span><input type="text" id="incControle" autocomplete="off"></label>'
				+ '<label class="campo"><span>Quantidade <span class="muted" id="incUn"></span></span><input type="text" id="incQtd" inputmode="decimal" autocomplete="off"></label>'
				+ '</div>'
				+ '<div class="muted">O produto entra com a quantidade na ' + ord(estado.ativa) + ' contagem e com zero nas outras contagens já existentes. '
				+ 'A quantidade é na unidade padrão do produto.</div>',
			aoAbrir: function (corpo) {
				var busca = corpo.querySelector('#incBusca'), listaEl = corpo.querySelector('#incLista');
				function pesquisa() {
					var t = busca.value.trim(), meu = ++seqBusca;
					if (t.length < 2 && !/^\d+$/.test(t)) { listaEl.innerHTML = '<div class="vz">Digite pelo menos 2 letras ou o código.</div>'; return; }
					listaEl.innerHTML = '<div class="vz">Pesquisando...</div>';
					var like = '%' + t.toUpperCase() + '%';
					consulta(SQL_PROD, [pS(t), pS(like), pS(like)]).then(function (rows) {
						if (meu !== seqBusca) return;
						if (!rows.length) { listaEl.innerHTML = '<div class="vz">Nenhum produto ativo encontrado.</div>'; return; }
						listaEl.innerHTML = rows.map(function (r) {
							return '<div data-cod="' + esc(txt(r.CODPROD)) + '" data-un="' + esc(txt(r.CODVOL)) + '" data-desc="' + esc(txt(r.DESCRPROD)) + '">'
								+ '<span class="c">' + esc(txt(r.CODPROD)) + '</span><span>' + esc(txt(r.DESCRPROD)) + '</span>'
								+ '<span class="u">' + esc(txt(r.CODVOL)) + '</span></div>';
						}).join('');
					}, function (e) { if (meu === seqBusca) listaEl.innerHTML = '<div class="vz">' + esc(e.message) + '</div>'; });
				}
				busca.addEventListener('input', function () { clearTimeout(tmr); tmr = setTimeout(pesquisa, 350); });
				busca.addEventListener('keydown', function (ev) { if (ev.key === 'Enter') { clearTimeout(tmr); pesquisa(); } });
				listaEl.addEventListener('click', function (ev) {
					var d = ev.target.closest ? ev.target.closest('div[data-cod]') : null;
					if (!d) return;
					[].forEach.call(listaEl.querySelectorAll('div.on'), function (x) { x.classList.remove('on'); });
					d.classList.add('on');
					escolhido = { cod: d.getAttribute('data-cod'), un: d.getAttribute('data-un'), desc: d.getAttribute('data-desc') };
					corpo.querySelector('#incUn').textContent = '(' + escolhido.un + ')';
					corpo.querySelector('#incQtd').focus();
				});
				var loc = corpo.querySelector('#incLocal');
				loc.addEventListener('change', function () {
					var v = loc.value.trim(), desc = corpo.querySelector('#incLocalDesc');
					desc.textContent = '';
					if (!/^\d+$/.test(v)) return;
					consulta(SQL_LOCAL, [pI(v)]).then(function (rows) { desc.textContent = rows.length ? txt(rows[0].DESCRLOCAL) : 'Local não encontrado'; }, function () { /* só descrição */ });
				});
			},
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: 'Adicionar', classe: 'prim', icone: 'mais',
				acao: function (corpo) {
					var local = corpo.querySelector('#incLocal').value.trim(), controle = corpo.querySelector('#incControle').value;
					var qtd = lerNum(corpo.querySelector('#incQtd').value);
					if (!escolhido) { erroModal('Escolha o produto na lista.'); return false; }
					if (!/^\d+$/.test(local)) { erroModal('Informe o código do local (0 = sem local).'); return false; }
					if (qtd === null || isNaN(qtd) || qtd < 0) { erroModal('Informe a quantidade (maior ou igual a zero).'); return false; }
					var controleTgf = controle.trim() === '' ? ' ' : controle;
					var chave = [local, escolhido.cod, controleTgf, '0'].join('\u0001');
					return chamaAcao('incluir', 'Incluir item', paramsInventario().concat([
						{ n: 'NROCONTAGEM', t: 'I', v: estado.ativa },
						{ n: 'CODPROD', t: 'I', v: escolhido.cod },
						{ n: 'CODLOCAL', t: 'I', v: local },
						{ n: 'CONTROLE', t: 'S', v: controle.trim() },
						{ n: 'QTDEST', t: 'F', v: numEnvio(qtd) }
					])).then(function (msg) { carregar(chave, htmlMsg(msg)); });
				}
			}]
		});
	}

	/* ---------- REMOVER DO INVENTÁRIO (removerItensInventario) -------------------------- */
	function modalRemover() {
		if (!exigeSemPendencia('remover itens')) return;
		var itens = Object.keys(estado.sel).map(function (k) { return estado.porChave[k]; }).filter(Boolean);
		if (!itens.length) return;
		var contados = itens.filter(function (it) { return estado.seqs.some(function (s) { return it.q[s] !== null && it.q[s] !== undefined; }); }).length;
		var amostra = itens.slice(0, 8).map(function (it) {
			return '<li>' + esc(it.codProd + ' - ' + it.descr) + (it.controle.trim() ? ' <span class="muted">(controle ' + esc(it.controle.trim()) + ')</span>' : '') + '</li>';
		}).join('') + (itens.length > 8 ? '<li class="muted">... e mais ' + (itens.length - 8) + '</li>' : '');
		abreModal({
			titulo: 'Remover do inventário',
			corpo: 'Os <b>' + itens.length + '</b> item(ns) marcados saem da cópia e de todas as contagens e não participam do Ajuste de Estoque.'
				+ (contados ? '<br><b>' + contados + '</b> deles já têm quantidade contada, que será apagada.' : '')
				+ '<ul>' + amostra + '</ul>Esta operação não pode ser desfeita pela tela.',
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: 'Remover ' + itens.length + ' item(ns)', classe: 'perigo', icone: 'lixo',
				acao: function () {
					var lst;
					try { lst = itens.map(function (it) { return { k: it.k, t: itemTexto(it) }; }); }
					catch (e) { return Promise.reject(e); }
					return emLotes(lst, function (lote) {
						return chamaAcao('remover', 'Remover itens', paramsInventario().concat([
							{ n: 'ITENS', t: 'S', v: lote.map(function (x) { return x.t; }).join(';') }
						]));
					}).then(function (r) {
						estado.sel = {};
						carregar(null, htmlMsg(r.msgs.join('\n')));
					}, function (e) {
						(e.feitos || []).forEach(function (x) { delete estado.sel[x.k]; });
						if (e.feitos && e.feitos.length) carregar();
						throw e;
					});
				}
			}]
		});
	}

	/* ---------- CONTAGEM FINAL (gerarContagemFinal) ------------------------------------- */
	function modalFinal() {
		if (!exigeSemPendencia('gerar a contagem final')) return;
		if (estado.final) { mensagem('Contagem final', 'A contagem final já foi gerada: ' + ord(estado.final) + ' contagem.'); return; }
		var gravadas = contagensGravadas();
		if (!gravadas.length) { mensagem('Contagem final', 'Ainda não há contagem gravada neste inventário.'); return; }
		var padrao = gravadas.indexOf(estado.ativa) >= 0 ? estado.ativa : gravadas[gravadas.length - 1];
		abreModal({
			titulo: 'Gerar contagem final',
			corpo: 'O Ajuste de Estoque usa, para cada item, a <b>última</b> contagem gravada. Escolha a contagem que deve valer:'
				+ '<div class="radios" style="margin:8px 0">' + gravadas.map(function (c) {
					return '<label><input type="radio" name="finCont" value="' + c + '"' + (c === padrao ? ' checked' : '') + '> ' + ord(c) + ' contagem'
						+ (c === gravadas[gravadas.length - 1] ? ' <span class="muted">(a última: só é marcada como final)</span>' : '') + '</label>';
				}).join('') + '</div>'
				+ '<div class="muted">Se não for a última, é gravada a ' + ord(gravadas[gravadas.length - 1] + 1) + ' contagem igual à escolhida. '
				+ 'Itens contados só depois dela ficam iguais à cópia (sem ajuste). As contagens originais não mudam.</div>'
				+ '<div style="margin-top:6px"><b>Depois da contagem final o inventário fica só para consulta</b>: não recebe quantidades nem produtos novos.</div>',
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: 'Gerar contagem final', classe: 'escuro', icone: 'bandeira',
				acao: function (corpo) {
					var r = corpo.querySelector('input[name=finCont]:checked');
					if (!r) { erroModal('Escolha a contagem.'); return false; }
					return chamaAcao('gerarFinal', 'Gerar contagem final', paramsInventario().concat([
						{ n: 'NROCONTAGEM', t: 'I', v: r.value }
					])).then(function (msg) {
						estado.ativa = 0;
						estado.conf.segue = true;
						carregar(null, htmlMsg(msg) + '<br>Próximo passo: <b>Gerar ajuste de estoque</b>.');
					});
				}
			}]
		});
	}

	/* ---------- DESFAZER CONTAGEM FINAL (desfazerContagemFinal) -------------------------
	   'S': exclui a sequência da contagem final; 'M' (marca antiga, versão 2026-11-25): só retira a marca. */
	function modalDesfazerFinal() {
		if (!estado.final) { mensagem('Desfazer contagem final', 'O inventário não tem contagem final.'); return; }
		var gerada = estado.finalTipo === 'S';
		abreModal({
			titulo: 'Desfazer contagem final',
			corpo: (gerada
				? 'A <b>' + ord(estado.final) + ' contagem</b> (contagem final) será <b>excluída, com todas as quantidades dela</b>.'
					+ '<br>Se ela foi digitada pelos contadores (e só marcada como final), essas quantidades serão perdidas.'
				: 'A <b>' + ord(estado.final) + ' contagem</b> tem a marca antiga "M": ela <b>não será excluída</b>, apenas deixa de ser a final.')
				+ '<br><br>Depois disso o inventário volta a receber quantidades e produtos novos, e a contagem final pode ser gerada de novo.'
				+ '<div class="alerta">Se o ajuste de estoque já foi gerado, as notas continuam no sistema: desfazer a contagem final não estorna o ajuste.</div>',
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: gerada ? 'Excluir a ' + ord(estado.final) + ' contagem' : 'Retirar a marca de final', classe: gerada ? 'perigo' : 'prim', icone: 'desfazer',
				acao: function () {
					return chamaAcao('desfazerFinal', 'Desfazer contagem final', paramsInventario()).then(function (msg) {
						estado.ativa = 0;
						estado.conf.segue = true;
						carregar(null, htmlMsg(msg));
					});
				}
			}]
		});
	}

	/* ---------- AJUSTE DE ESTOQUE (serviços nativos da tela Ajuste de Estoque) -----------
	   1) AjusteEstoqueSP.gerarZero: itens da cópia sem nenhuma contagem entram com zero (viram falta);
	   2) AjusteEstoqueSP.ajustarEstoque: notas de entrada (sobras) e saída (faltas), cópia x última contagem de cada item.
	   Mesmos parâmetros da tela nativa: { params: [{ codEmp, dtContagem, dtCopia, isAjustePorSerie, tipoPreco }] }. */
	function resumoAjuste() {
		var r = { sobras: 0, faltas: 0, zerar: 0 };
		estado.itens.forEach(function (it) {
			var cop = it.naCopia && it.copia !== null ? it.copia : 0;
			var e = efetivo(it, contagensGravadas().slice(-1)[0] || 0, false);
			if (!e) { if (it.naCopia && cop !== 0) r.zerar++; return; }
			var d = arred(e.v - cop, it.dec);
			if (d > 0) r.sobras++; else if (d < 0) r.faltas++;
		});
		return r;
	}
	function notas(no) {
		var n = no && val(no.nuNota !== undefined ? no.nuNota : no);
		return lista(n).map(val).filter(function (x) { return x !== null && x !== undefined && x !== ''; });
	}
	function modalAjuste() {
		if (!exigeSemPendencia('gerar o ajuste')) return;
		if (!estado.final) { mensagem('Ajuste de estoque', 'Gere a contagem final antes do ajuste de estoque.'); return; }
		var r = resumoAjuste(), pref = lePref();
		abreModal({
			titulo: 'Gerar ajuste de estoque', tamanho: 'larga',
			corpo: '<div>Confronto: <b>cópia ' + esc(estado.copia) + '</b> x <b>' + ord(estado.final) + ' contagem (final)</b> de ' + esc(estado.dtCont) + '.</div>'
				+ '<div class="resumo-aj">'
				+ '<div><b>' + r.sobras + '</b><span>item(ns) com sobra<br>(nota de entrada)</span></div>'
				+ '<div><b>' + r.faltas + '</b><span>item(ns) com falta<br>(nota de saída)</span></div>'
				+ '<div><b>' + r.zerar + '</b><span>item(ns) da cópia sem contagem<br>(gerar zero: viram falta)</span></div>'
				+ '</div>'
				+ '<ol class="passos"><li><b>Gerar zero</b>: os itens da cópia sem nenhuma contagem entram com quantidade zero.</li>'
				+ '<li><b>Ajuste</b>: lança as notas de entrada (sobras) e saída (faltas) pelos modelos de nota da empresa, como a tela nativa Ajuste de Estoque.</li></ol>'
				+ '<label class="campo" style="max-width:360px"><span>Preço unitário <span class="obg">*</span></span><select id="ajPreco">'
				+ '<option value="">Selecione</option>' + PRECOS.map(function (p) {
					return '<option value="' + p[0] + '"' + (pref.tipoPreco === p[0] ? ' selected' : '') + '>' + esc(p[1]) + '</option>';
				}).join('') + '</select></label>'
				+ '<div class="alerta">As notas são geradas no estoque. Não gere o ajuste mais de uma vez para o mesmo inventário.</div>',
			botoes: [{ rotulo: 'Cancelar' }, {
				rotulo: 'Gerar ajuste', classe: 'ajuste', icone: 'ajuste',
				acao: function (corpo) {
					var preco = corpo.querySelector('#ajPreco').value;
					if (!preco) { erroModal('Escolha o preço unitário.'); return false; }
					gravaPref({ tipoPreco: preco });
					var p = { codEmp: Number(estado.emp), dtContagem: estado.dtCont, dtCopia: estado.copia, isAjustePorSerie: 'false' };
					var passo = corpo.querySelector('.passos');
					var marca = function (i) { [].forEach.call(passo.children, function (li, j) { li.className = j < i ? 'ok' : (j === i ? 'rodando' : ''); }); };
					marca(0);
					return comLicenca(RECURSOS.ajuste, 'Gerar zero', function (rec) {
						return requisita('mgeinvent', 'AjusteEstoqueSP.gerarZero', { params: [p] }, rec, 'Gerar zero');
					}).then(function () {
						marca(1);
						var p2 = {}; Object.keys(p).forEach(function (k) { p2[k] = p[k]; }); p2.tipoPreco = preco;
						return comLicenca(RECURSOS.ajuste, 'Ajustar estoque', function (rec) {
							return requisita('mgeinvent', 'AjusteEstoqueSP.ajustarEstoque', { params: [p2] }, rec, 'Ajustar estoque');
						});
					}).then(function (res) {
						marca(2);
						var ent = notas(res.corpo.notasEntrada), sai = notas(res.corpo.notasSaida);
						setTimeout(function () { mostraNotas(ent, sai, res.msg, r, preco); }, 0);
						carregar();
					});
				}
			}]
		});
	}
	/* RETORNO DO AJUSTE: notas geradas com os dados da TGFCAB e o Nro. único clicável, que abre a nota na central
	   (mesmo link dos botões de ação dos outros projetos: /mge/system.jsp#app/<tela em base64>/<filtro em base64>):
	   entrada (sobras) na Central de Compras, saída (faltas) na Central de Notas. */
	var CENTRAL = { entrada: 'br.com.sankhya.com.mov.CentralNotas_COMPRA', saida: 'br.com.sankhya.com.mov.CentralNotas' };
	var NOME_CENTRAL = { entrada: 'Central de Compras', saida: 'Central de Notas' };
	var STATUS_NOTA = { L: 'Liberada', A: 'Em atendimento', P: 'Pendente' };
	function linkCentral(tela, nuNota, codTipOper) {
		var filtro = '{"NUNOTA": ' + nuNota + (codTipOper ? ', "CODTIPOPER": ' + codTipOper : '') + ' }';
		return '/mge/system.jsp#app/' + btoa(tela) + '/' + btoa(filtro);
	}
	function sqlNotas(n) {
		return "SELECT CAB.NUNOTA, CAB.NUMNOTA, CAB.CODTIPOPER, " + limpa('TPO.DESCROPER') + " AS DESCROPER, " +
			"       TO_CHAR(CAB.DTNEG, 'DD/MM/YYYY') AS DTNEG, CAB.VLRNOTA, CAB.STATUSNOTA, " +
			"       (SELECT COUNT(1) FROM TGFITE ITE WHERE ITE.NUNOTA = CAB.NUNOTA) AS ITENS " +
			"  FROM TGFCAB CAB LEFT JOIN TGFTOP TPO ON TPO.CODTIPOPER = CAB.CODTIPOPER AND TPO.DHALTER = CAB.DHTIPOPER " +
			" WHERE CAB.NUNOTA IN (" + new Array(n + 1).join('?, ').replace(/, $/, '') + ") ORDER BY CAB.NUNOTA";
	}
	function mostraNotas(ent, sai, msg, resumo, preco) {
		var todas = ent.concat(sai);
		var nomePreco = (PRECOS.filter(function (p) { return p[0] === preco; })[0] || [preco, preco])[1];
		var FM = new Intl.NumberFormat('pt-BR', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
		var monta = function (dados) {
			var tabela = function (tipo, tit, lst) {
				var cab = '<div class="notas-tit ' + tipo + '"><b>' + tit + '</b><span class="muted">' + lst.length + ' nota(s) &middot; abre na ' + NOME_CENTRAL[tipo] + '</span></div>';
				if (!lst.length) return '<div class="notas">' + cab + '<div class="muted">Nenhuma nota.</div></div>';
				return '<div class="notas">' + cab + '<table class="tab-notas"><thead><tr><th>Nro. único</th><th>Nº nota</th><th>TOP</th><th>Data</th>'
					+ '<th class="n">Itens</th><th class="n">Valor</th><th>Situação</th></tr></thead><tbody>'
					+ lst.map(function (nu) {
						var d = dados[String(nu)] || {};
						var top = d.CODTIPOPER ? txt(d.CODTIPOPER) + (d.DESCROPER ? ' - ' + txt(d.DESCROPER) : '') : '';
						var vlr = num(d.VLRNOTA);
						return '<tr><td><a class="link-nota" href="' + esc(linkCentral(CENTRAL[tipo], nu, txt(d.CODTIPOPER))) + '" target="_top" title="Abrir a nota '
							+ esc(nu) + ' na ' + NOME_CENTRAL[tipo] + '">' + esc(nu) + '</a></td>'
							+ '<td>' + esc(txt(d.NUMNOTA)) + '</td><td class="top" title="' + esc(top) + '">' + esc(top) + '</td>'
							+ '<td>' + esc(txt(d.DTNEG)) + '</td><td class="n">' + esc(txt(d.ITENS)) + '</td>'
							+ '<td class="n">' + (vlr === null ? '' : 'R$ ' + FM.format(vlr)) + '</td>'
							+ '<td>' + esc(STATUS_NOTA[txt(d.STATUSNOTA)] || txt(d.STATUSNOTA)) + '</td></tr>';
					}).join('') + '</tbody></table></div>';
			};
			return '<div class="aj-ok">' + (todas.length
					? 'Ajuste gerado: <b>cópia ' + esc(estado.copia) + '</b> x <b>' + ord(estado.final) + ' contagem (final)</b> de ' + esc(estado.dtCont) + '.'
					: 'Nenhuma nota foi gerada: não há divergência entre a cópia e a contagem final.') + '</div>'
				+ (resumo ? '<div class="resumo-aj">'
					+ '<div><b>' + resumo.sobras + '</b><span>item(ns) com sobra</span></div>'
					+ '<div><b>' + resumo.faltas + '</b><span>item(ns) com falta</span></div>'
					+ '<div><b>' + resumo.zerar + '</b><span>item(ns) zerado(s)<br>(sem contagem)</span></div></div>' : '')
				+ tabela('entrada', 'Entrada (sobras)', ent) + tabela('saida', 'Saída (faltas)', sai)
				+ '<div class="muted" style="margin-top:8px">Preço unitário: ' + esc(nomePreco) + '. Clique no Nro. único para abrir a nota.'
				+ (msg ? '<br>' + htmlMsg(msg) : '') + '</div>';
		};
		abreModal({ titulo: 'Ajuste de estoque gerado', tamanho: 'larga', corpo: monta({}) });
		if (!todas.length) return;
		// completa com os dados das notas (sem eles, o link abre a nota só pelo Nro. único)
		consulta(sqlNotas(todas.length), todas.map(function (n) { return pI(n); })).then(function (rows) {
			var dados = {};
			rows.forEach(function (r) { dados[txt(r.NUNOTA)] = r; });
			if (modalAtual && modalAtual.titulo === 'Ajuste de estoque gerado') $('modalCorpo').innerHTML = monta(dados);
		}, function (e) { log('falha ao ler as notas do ajuste', e && e.message); });
	}

	/* ---------- EXPORTAR PARA EXCEL (.xlsx gerado no navegador) ------------------------- */
	var CRC_TAB = (function () {
		var t = new Uint32Array(256);
		for (var n = 0; n < 256; n++) { var c = n; for (var k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; t[n] = c >>> 0; }
		return t;
	})();
	function crc32(b) { var c = 0xFFFFFFFF; for (var i = 0; i < b.length; i++) c = CRC_TAB[(c ^ b[i]) & 0xFF] ^ (c >>> 8); return (c ^ 0xFFFFFFFF) >>> 0; }
	// zip sem compressão (método "stored"), suficiente para o .xlsx
	function zip(arquivos) {
		var enc = new TextEncoder(), partes = [], central = [], ofs = 0;
		function u16(v) { return [v & 255, (v >>> 8) & 255]; }
		function u32(v) { return [v & 255, (v >>> 8) & 255, (v >>> 16) & 255, (v >>> 24) & 255]; }
		arquivos.forEach(function (a) {
			var nome = enc.encode(a.nome), dados = enc.encode(a.texto), crc = crc32(dados);
			var cab = [].concat(u32(0x04034b50), u16(20), u16(0x0800), u16(0), u16(0), u16(0x21), u32(crc), u32(dados.length), u32(dados.length), u16(nome.length), u16(0));
			partes.push(new Uint8Array(cab), nome, dados);
			central.push([].concat(u32(0x02014b50), u16(20), u16(20), u16(0x0800), u16(0), u16(0), u16(0x21), u32(crc), u32(dados.length), u32(dados.length),
				u16(nome.length), u16(0), u16(0), u16(0), u16(0), u32(0), u32(ofs)), nome);
			ofs += cab.length + nome.length + dados.length;
		});
		var tamCentral = 0;
		central.forEach(function (c, i) {
			if (i % 2 === 0) { partes.push(new Uint8Array(c)); tamCentral += c.length; } else { partes.push(c); tamCentral += c.length; }
		});
		partes.push(new Uint8Array([].concat(u32(0x06054b50), u16(0), u16(0), u16(arquivos.length), u16(arquivos.length), u32(tamCentral), u32(ofs), u16(0))));
		return new Blob(partes, { type: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' });
	}
	function xmlEsc(s) { return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/[\x00-\x08\x0B\x0C\x0E-\x1F]/g, ' '); }
	function colLetra(i) { var s = ''; i++; while (i > 0) { var m = (i - 1) % 26; s = String.fromCharCode(65 + m) + s; i = Math.floor((i - 1) / 26); } return s; }
	// linhas: [[{ v, n: true (número), s: estilo }]]; estilos: 0 normal, 1 cabeçalho
	function xlsx(nomeAba, larguras, linhas) {
		var rows = linhas.map(function (ln, r) {
			return '<row r="' + (r + 1) + '">' + ln.map(function (c, i) {
				var ref = colLetra(i) + (r + 1), s = c.s ? ' s="' + c.s + '"' : '';
				if (c.v === null || c.v === undefined || c.v === '') return '<c r="' + ref + '"' + s + '/>';
				if (c.n) return '<c r="' + ref + '"' + s + '><v>' + c.v + '</v></c>';
				return '<c r="' + ref + '"' + s + ' t="inlineStr"><is><t xml:space="preserve">' + xmlEsc(c.v) + '</t></is></c>';
			}).join('') + '</row>';
		}).join('');
		var ultima = colLetra(linhas[0].length - 1) + linhas.length;
		var sheet = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
			+ '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
			+ '<sheetViews><sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>'
			+ '<cols>' + larguras.map(function (w, i) { return '<col min="' + (i + 1) + '" max="' + (i + 1) + '" width="' + w + '" customWidth="1"/>'; }).join('') + '</cols>'
			+ '<sheetData>' + rows + '</sheetData><autoFilter ref="A1:' + ultima + '"/></worksheet>';
		return zip([
			{ nome: '[Content_Types].xml', texto: '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
				+ '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>'
				+ '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
				+ '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
				+ '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>' },
			{ nome: '_rels/.rels', texto: '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
				+ '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>' },
			{ nome: 'xl/workbook.xml', texto: '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
				+ 'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="' + xmlEsc(nomeAba) + '" sheetId="1" r:id="rId1"/></sheets>'
				+ '<definedNames><definedName name="_xlnm._FilterDatabase" localSheetId="0" hidden="1">\'' + xmlEsc(nomeAba) + '\'!$A$1:$' + ultima.replace(/(\d+)$/, '$$$1') + '</definedName></definedNames></workbook>' },
			{ nome: 'xl/worksheets/sheet1.xml', texto: sheet },
			{ nome: 'xl/_rels/workbook.xml.rels', texto: '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
				+ '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
				+ '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>' },
			{ nome: 'xl/styles.xml', texto: '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
				+ '<fonts count="2"><font><sz val="10"/><name val="Arial"/></font><font><b/><sz val="10"/><color rgb="FFFFFFFF"/><name val="Arial"/></font></fonts>'
				+ '<fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>'
				+ '<fill><patternFill patternType="solid"><fgColor rgb="FF2E7D36"/><bgColor indexed="64"/></patternFill></fill></fills>'
				+ '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
				+ '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
				+ '<cellXfs count="2"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
				+ '<xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/></cellXfs>'
				+ '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>' }
		]);
	}
	function exportarExcel() {
		var itens = linhasVisiveis.length ? linhasVisiveis : visiveis();
		if (!itens.length) { mensagem('Exportar para Excel', 'Nenhum item para exportar.'); return; }
		var conts = contagens();
		var cab = ['Produto', 'Descrição', 'Referência', 'Cód. grupo', 'Grupo', 'Un.', 'Decimais', 'Local', 'Desc. local', 'Controle']
			.concat(['Tipo de estoque', 'Parceiro']).concat(['Cópia'])
			.concat(conts.map(function (c) { return ord(c) + ' contagem' + (c === estado.final ? ' (final)' : ''); }))
			.concat(['Diferença (' + nomeLado(estado.conf.b) + ' - ' + nomeLado(estado.conf.a) + ')']);
		var larg = [10, 50, 20, 10, 30, 6, 9, 8, 22, 16].concat([26, 30]).concat([14]).concat(conts.map(function () { return 14; })).concat([16]);
		var nv = function (v, dec) { return v === null || v === undefined ? { v: '' } : { v: numEnvio(arred(v, dec)), n: true }; };
		var linhas = [cab.map(function (t) { return { v: t, s: 1 }; })].concat(itens.map(function (it) {
			var l = [{ v: it.codProd, n: true }, { v: it.descr }, { v: it.ref }, { v: it.codGrupo, n: !!it.codGrupo }, { v: it.grupo }, { v: it.codVol }, { v: it.dec, n: true },
				{ v: it.codLocal, n: true }, { v: it.descrLocal }, { v: it.controle.trim() }];
			l.push({ v: tipoEstoque(it).rot }, { v: it.codParc !== '0' ? it.codParc + (it.nomeParc ? ' - ' + it.nomeParc : '') : '' });
			l.push(it.naCopia ? nv(it.copia === null ? 0 : it.copia, it.dec) : { v: '' });
			conts.forEach(function (c) {
				var q = it.q[c + 1];
				if (c === estado.ativa && temPend(it) && estado.pend[it.k] !== '') q = lerNum(estado.pend[it.k]);
				l.push(nv(q === undefined ? null : q, it.dec));
			});
			l.push(nv(diferenca(it), it.dec));
			return l;
		}));
		var blob = xlsx('Contagem', larg, linhas);
		var nome = 'Contagem_' + estado.emp + '_' + estado.copia.replace(/\//g, '-') + (estado.dtCont !== estado.copia ? '_cont_' + estado.dtCont.replace(/\//g, '-') : '') + '.xlsx';
		var a = document.createElement('a');
		a.href = URL.createObjectURL(blob);
		a.download = nome;
		document.body.appendChild(a);
		a.click();
		setTimeout(function () { URL.revokeObjectURL(a.href); document.body.removeChild(a); }, 2000);
		aviso('Exportados <b>' + itens.length + '</b> item(ns) para <b>' + esc(nome) + '</b>' + (qtdPend() ? ' (inclui quantidades ainda não gravadas)' : '') + '.', 'info');
	}

	/* ---------- AJUDA (?): o que cada botão de ação faz -------------------------------- */
	function modalAjuda() {
		var item = function (classe, ic, rotulo, texto, detalhes) {
			return '<div class="ajuda-item"><div><span class="btn ac ' + classe + '">' + icone(ic) + esc(rotulo) + '</span></div>'
				+ '<div><p>' + texto + '</p>' + (detalhes && detalhes.length ? '<ul><li>' + detalhes.join('</li><li>') + '</li></ul>' : '') + '</div></div>';
		};
		abreModal({
			titulo: 'Ajuda - botões da contagem', tamanho: 'larga',
			rodapeInfo: '<span class="muted">Inventário Diário Agrisan &middot; versão ' + VERSAO + '</span>',
			corpo: '<div class="ajuda">'
				+ '<div class="ajuda-fluxo"><b>Fluxo do inventário diário:</b> o job gera de madrugada a cópia dos produtos que giraram no último dia de '
				+ 'trabalho (empresas da preferência AD_INVDIAEMP) &rarr; e-mail com o Excel para imprimir e alerta aos responsáveis &rarr; '
				+ 'contagem hoje nesta tela &rarr; <b>Gerar contagem final</b> &rarr; <b>Gerar ajuste de estoque</b>. '
				+ 'Produto da cópia só movimenta estoque depois de contado (trava de movimentação sem inventário).'
				+ '<br><b>Ao abrir</b>, a tela já vem na contagem do dia (cópia do último dia de trabalho, contagem hoje). A faixa verde/amarela/vermelha '
				+ 'mostra, por empresa, se a cópia foi gerada e quantos produtos já foram contados; clique numa empresa para abri-la. '
				+ '<b>Agenda</b>: dias de trabalho (seg-sex / seg-sáb) e feriados, usados pelo job, pela trava e por esta tela.'
				+ '<br><b>Rodapé</b>: Total Estoque (estoque atual), Total Cópia e Total Contagens '
				+ '(uma soma por contagem) dos itens exibidos; use a pesquisa para totalizar um produto ou grupo.</div>'
				+ item('verde', 'mais', 'Adicionar produto',
					'Inclui no inventário um produto que <b>não estava na cópia</b> de estoque (achado na contagem).',
					['Pesquise o produto (código, descrição ou referência), informe local, controle (lote) e a quantidade na unidade padrão do produto.',
						'Entra com a quantidade na contagem em digitação e com zero nas outras contagens já existentes.',
						'Na grade, aparece com a tag NOVO e cópia "\u2013". No ajuste, a quantidade vira sobra (nota de entrada).',
						'Indisponível depois da contagem final.'])
				+ item('vermelho', 'lixo', 'Remover do inventário',
					'Tira os itens <b>marcados</b> (caixa à esquerda da linha) do inventário, para não participarem da contagem nem do ajuste.',
					['Apaga o item da cópia e de todas as contagens, inclusive quantidades já contadas.',
						'Não pode ser desfeito pela tela.'])
				+ item('excel', 'excel', 'Exportar Excel',
					'Gera uma planilha <b>.xlsx</b> com a lista exibida na grade (filtros e pesquisa aplicados).',
					['Colunas: produto, descrição, grupo, unidade, local, controle, cópia, cada contagem e a diferença do confronto escolhido.',
						'As quantidades saem como número, com as casas decimais do produto.'])
				+ item('escuro', 'bandeira', 'Gerar contagem final',
					'Define qual contagem vale para o Ajuste de Estoque. A <b>última contagem é sempre a final</b>.',
					['Escolhendo a última contagem, ela só é marcada como final. Escolhendo uma anterior, é gravada uma nova contagem igual a ela.',
						'Itens contados só depois da contagem escolhida ficam iguais à cópia (sem ajuste).',
						'Depois dela o inventário fica só para consulta: não recebe quantidades nem produtos novos. Só pode haver uma contagem final.'])
				+ item('ambar', 'desfazer', 'Desfazer contagem final',
					'Volta o inventário para antes da contagem final, para corrigir quantidades ou gerar a final de novo.',
					['<b>Exclui</b> a contagem final (linhas com AD_CONTFINAL = "S"), com todas as quantidades dela.',
						'Atenção: se a contagem final era a última contagem digitada (só marcada como final), as quantidades digitadas nela são perdidas.',
						'Não estorna um ajuste de estoque já gerado: as notas continuam no sistema.'])
				+ item('ajuste', 'ajuste', 'Gerar ajuste de estoque',
					'Lança no estoque a diferença entre a <b>cópia</b> e a <b>contagem final</b>, pelas rotinas nativas da tela Ajuste de Estoque.',
					['1º <b>Gerar zero</b>: itens da cópia que não foram contados entram com zero (viram falta).',
						'2º <b>Ajuste</b>: nota de entrada para as sobras e nota de saída para as faltas, pelos modelos de nota da empresa, com o preço unitário escolhido.',
						'Habilitado só depois da contagem final. As notas geradas aparecem no fim. Não gere o ajuste duas vezes para o mesmo inventário.'])
				+ '<div class="ajuda-botoes"><b>Botões de ação nesta base</b> (instância ' + INSTANCIA_ACOES + ', lidos da TSIBTA pela classe Java):'
				+ '<table><tbody>' + Object.keys(CLASSES).map(function (k) {
					var a = acoes[k];
					return '<tr><td>' + esc(NOMES_ACOES[k]) + '</td><td class="muted">' + CLASSES[k] + '</td><td>'
						+ (a ? '<span class="ok">ID ' + esc(a.id) + '</span>' + (a.repetidos > 1 ? ' <span class="muted">(' + a.repetidos + ' botões com a classe; usa o 1º)</span>' : '')
							: '<span class="falta">não encontrado</span>') + '</td></tr>';
				}).join('') + '</tbody></table>'
				+ (acoesErro ? '<div class="modal-erro">Erro ao ler a TSIBTA: ' + esc(acoesErro) + '</div>' : '') + '</div>'
				+ '</div>'
		});
	}

	/* ---------- SEM A MOLDURA NATIVA DO DASHBOARD (mesma técnica do dash Curva ABC MP) ---- */
	var TEXTO_PAINEL_NATIVO = 'Esconder ao atualizar';
	function ocupaDashboard(tentativa) {
		tentativa = tentativa || 0;
		var cadeia = [], achou = false;
		try {
			var w = window;
			while (w !== w.top && w.frameElement) {
				cadeia.push(w.frameElement);
				var doc = w.parent.document;
				if ((doc.body && doc.body.textContent || '').indexOf(TEXTO_PAINEL_NATIVO) >= 0) { achou = true; break; }
				w = w.parent;
			}
			if (!achou) {
				if (tentativa < 5) setTimeout(function () { ocupaDashboard(tentativa + 1); }, 600);
				return;
			}
			cadeia.forEach(function (fe) {
				var d = fe.ownerDocument;
				if (!d.getElementById('contTelaCheia')) {
					var st = d.createElement('style');
					st.id = 'contTelaCheia';
					st.textContent = 'iframe[data-cont-tela-cheia]{position:fixed!important;top:0!important;left:0!important;' +
						'right:auto!important;bottom:auto!important;width:100vw!important;height:100vh!important;max-width:none!important;' +
						'max-height:none!important;margin:0!important;padding:0!important;border:0!important;transform:none!important;' +
						'z-index:2147483000!important;background:#f3f4f2!important;visibility:visible!important;display:block!important}' +
						'html,body{overflow:hidden!important}';
					(d.head || d.documentElement).appendChild(st);
				}
				fe.setAttribute('data-cont-tela-cheia', 'S');
			});
			document.documentElement.classList.add('sem-moldura');
		} catch (e) { /* outra origem ou estrutura diferente: mantém a moldura */ }
	}

	/* ---------- EVENTOS --------------------------------------------------------------- */
	function init() {
		log('versão', VERSAO);
		carregaAcoes(); // IDs dos botões de ação desta base (TSIBTA)
		ocupaDashboard();
		sessao = achaSessao();
		recursoDash = achaRecurso();
		log('sessão', sessao ? 'ok' : 'não encontrada', 'recurso do dashboard', recursoDash.resourceID || '(nenhum)');

		// ícones dos botões fixos
		[['btnIncluir', 'mais'], ['btnExcel', 'excel'], ['btnFinal', 'bandeira'], ['btnDesfazerFinal', 'desfazer'], ['btnAjuste', 'ajuste'], ['btnDesfazer', 'desfazer']]
			.forEach(function (b) { $(b[0]).insertAdjacentHTML('afterbegin', icone(b[1])); });

		$('selEmp').addEventListener('change', function () { carregaCopias().catch(function (e) { aviso(htmlMsg(e.message)); }); });
		$('selCopia').addEventListener('change', function () { carregaDatasContagem().catch(function (e) { aviso(htmlMsg(e.message)); }); });
		$('btnAbrir').addEventListener('click', abrir);
		$('btnSalvar').addEventListener('click', salvar);
		$('btnDesfazer').addEventListener('click', desfazer);
		$('btnIncluir').addEventListener('click', modalIncluir);
		$('btnRemover').addEventListener('click', modalRemover);
		$('btnExcel').addEventListener('click', exportarExcel);
		$('btnFinal').addEventListener('click', modalFinal);
		$('btnDesfazerFinal').addEventListener('click', modalDesfazerFinal);
		$('btnAjuste').addEventListener('click', modalAjuste);
		$('btnAjuda').addEventListener('click', modalAjuda);
		$('btnNova').addEventListener('click', modalContagens);
		$('segCont').addEventListener('click', function (ev) {
			var b = ev.target.closest ? ev.target.closest('button[data-c]') : null;
			if (b) trocaAtiva(Number(b.getAttribute('data-c')));
		});
		$('confA').addEventListener('change', function () { estado.conf.a = Number(this.value); render(); });
		$('confB').addEventListener('change', function () {
			estado.conf.b = Number(this.value);
			estado.conf.segue = estado.conf.b === estado.ativa;
			render();
		});
		$('gridHead').addEventListener('click', function (ev) {
			if (ev.target.id === 'chkTodos') {
				var marca = ev.target.checked;
				linhasVisiveis.forEach(function (it) { if (marca) estado.sel[it.k] = true; else delete estado.sel[it.k]; });
				renderBody(); atualizaBarra();
				return;
			}
			var th = ev.target.closest ? ev.target.closest('th[data-c]') : null;
			if (th) trocaAtiva(Number(th.getAttribute('data-c')));
		});
		$('gridBody').addEventListener('change', function (ev) {
			if (!ev.target.classList.contains('chk-it')) return;
			var tr = ev.target.closest('tr'), it = estado.itens[Number(tr.getAttribute('data-i'))];
			if (ev.target.checked) estado.sel[it.k] = true; else delete estado.sel[it.k];
			tr.classList.toggle('marcada', ev.target.checked);
			atualizaBarra();
		});
		$('gridBody').addEventListener('input', function (ev) {
			if (ev.target.classList.contains('q')) digitou(ev.target);
			else if (ev.target.classList.contains('cl')) digitouCtl(ev.target);
		});
		$('gridBody').addEventListener('focusin', function (ev) { if (ev.target.classList.contains('q') || ev.target.classList.contains('cl')) ev.target.select(); });
		$('gridBody').addEventListener('keydown', function (ev) {
			var t = ev.target, ehCtl = t.classList.contains('cl');
			if (!t.classList.contains('q') && !ehCtl) return;
			if (ev.key === 'Enter' || ev.key === 'ArrowDown') { ev.preventDefault(); moveFoco(t, ev.shiftKey && ev.key === 'Enter' ? -1 : 1); }
			else if (ev.key === 'ArrowUp') { ev.preventDefault(); moveFoco(t, -1); }
			else if (ev.key === 'Escape') {
				// volta o valor gravado da célula
				var it = estado.itens[Number(t.closest('tr').getAttribute('data-i'))];
				if (ehCtl) { t.value = it.controle.trim(); digitouCtl(t); }
				else { t.value = fin(it.q[estado.ativa + 1], it.dec); digitou(t); }
			}
		});
		var tmrBusca;
		$('txtBusca').addEventListener('input', function () {
			clearTimeout(tmrBusca);
			tmrBusca = setTimeout(function () { estado.busca = $('txtBusca').value.trim(); renderBody(); atualizaBarra(); }, 200);
		});
		$('txtBusca').addEventListener('keydown', function (ev) {
			if (ev.key !== 'Enter') return;
			clearTimeout(tmrBusca);
			estado.busca = $('txtBusca').value.trim(); renderBody(); atualizaBarra();
			var primeiro = $('gridBody').querySelector('input.q');
			if (primeiro) { primeiro.focus(); primeiro.select(); }
		});
		$('chkNaoCont').addEventListener('change', function () { estado.naoCont = this.checked; renderBody(); atualizaBarra(); });
		$('chkDiv').addEventListener('change', function () { estado.comDiv = this.checked; renderBody(); atualizaBarra(); });
		$('modalFecha').addEventListener('click', function () {
			var b = modalAtual && modalAtual.botoes && modalAtual.botoes[0];
			if (b && b.acao && b.rotulo === 'Cancelar') b.acao($('modalCorpo'));
			fechaModal();
		});
		document.addEventListener('keydown', function (ev) {
			if ((ev.ctrlKey || ev.metaKey) && (ev.key === 's' || ev.key === 'S')) { ev.preventDefault(); if (!$('btnSalvar').disabled) salvar(); }
			else if (ev.key === 'Escape' && modalAtual) $('modalFecha').click();
		});
		window.addEventListener('pagehide', fechaLicencas);
		// colunas acompanham a largura da tela
		var tmrCols;
		var reajusta = function () { clearTimeout(tmrCols); tmrCols = setTimeout(ajustaColunas, 80); };
		if (window.ResizeObserver) new ResizeObserver(reajusta).observe($('gridScroll'));
		window.addEventListener('resize', reajusta);
		window.addEventListener('beforeunload', function (ev) {
			if (qtdPend()) { ev.preventDefault(); ev.returnValue = 'Há quantidades não gravadas.'; return ev.returnValue; }
		});

		$('btnAgenda').addEventListener('click', modalAgenda);
		$('diaInv').addEventListener('click', function (ev) {
			var b = ev.target.closest ? ev.target.closest('button[data-emp]') : null;
			if (b) abrirDoDia(b.getAttribute('data-emp'));
		});

		render();
		// 1º preferências e agenda (cópia esperada hoje); 2º listas; abre direto a contagem do dia da empresa
		carregaPrefsDia().then(function () {
			renderDia();
			return carregaEmpresas();
		}).then(function () {
			var copia = $('selCopia').value;
			if (!$('selEmp').value || !copia) return;
			if (dia.atual && copia === dia.atual.dtCopia) abrir();          // contagem do dia
			else if (dia.atual) aviso('A cópia do dia (' + esc(dia.atual.dtCopia) + ') ainda não existe para a empresa ' + esc($('selEmp').value)
				+ '. Aberta a cópia mais recente (' + esc(copia) + ') para consulta: clique em <b>Abrir</b>.', 'info');
			else if (lePref().emp === $('selEmp').value) abrir();       // dia sem inventário: a última usada, para consulta
		}).catch(function (e) {
			aviso('<b>Não foi possível carregar as listas:</b><br>' + htmlMsg(e.message || String(e)));
		});
	}
	if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init); else init();
})();

</script>
</body>
</html>
