<%@ page language="java" contentType="text/html; charset=ISO-8859-1" pageEncoding="UTF-8" isELIgnored ="false"%>
<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">
<%@ page import="java.util.*" %>
<%@ taglib uri="http://java.sun.com/jstl/core_rt" prefix="c" %>
<%@ taglib prefix="snk" uri="/WEB-INF/tld/sankhyaUtil.tld" %>
<html>
<head>
	<title>Inventário Diário - Contagem de Estoque</title>
	<meta http-equiv="X-UA-Compatible" content="IE=edge">
	<link rel="stylesheet" type="text/css" href="${BASE_FOLDER}/css/inventarioDiario.css">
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

	<script type="text/javascript" src="${BASE_FOLDER}/js/inventarioDiario.js"></script>
</body>
</html>
