package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.contar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.executar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fmt;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.handleException;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.lerItens;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toBigDecimal;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toTimestamp;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.vazio;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.List;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.ItemInventario;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO AGRISAN - REMOVE ITENS DA COPIA PARA NAO PARTICIPAREM DO INVENTARIO.
 *
 * O AJUSTE NATIVO PARTE DAS CONTAGENS E FAZ LEFT JOIN COM A COPIA: SE SO A LINHA DA COPIA FOR APAGADA E O ITEM
 * TIVER CONTAGEM, O AJUSTE CONFRONTA A CONTAGEM COM COPIA ZERO E GERA ENTRADA DE TUDO. POR ISSO A REMOCAO APAGA
 * O ITEM DA COPIA (SEQUENCIA 1 NA DATA DA COPIA) E DE TODAS AS CONTAGENS (SEQUENCIA > 1 NA DATA DA CONTAGEM).
 * SEM LINHA EM NENHUMA DAS DUAS, O "GERAR ZERO" E O AJUSTE NATIVOS IGNORAM O ITEM.
 *
 * ITEM = CODEMP / CODLOCAL / CODPROD / CODPARC / CONTROLE (TODOS OS CODVOL / TIPO DO ITEM SAO REMOVIDOS).
 *
 * PARAMETROS:
 *  CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA, OPCIONAL: SEM ELA USA A DATA DA COPIA),
 *  ITENS (TEXTO): CODLOCAL|CODPROD|CONTROLE|CODPARC SEPARADOS POR ";". EX.: "0|9||0;0|2477||0"
 */
public class removerItensInventario implements AcaoRotinaJava {

	private static final String MESMO_ITEM = "CODEMP = :CODEMP AND CODLOCAL = :CODLOCAL AND CODPROD = :CODPROD "
			+ "AND CODPARC = :CODPARC AND CONTROLE = :CONTROLE ";

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Object paramContagem = ctx.getParam("DTCONTAGEM");
			Timestamp dtContagem = vazio(paramContagem) ? dtCopia : toTimestamp(paramContagem, "Data da contagem");
			List<ItemInventario> itens = lerItens(ctx.getParam("ITENS"));

			ctx.setMensagemRetorno(remover(codEmp, dtCopia, dtContagem, itens));
		} catch (Exception e) {
			handleException(e, "removerItensInventario");
		}
	}

	public static String remover(BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem, List<ItemInventario> itens) throws Exception {
		if (itens.isEmpty()) {
			throw new IllegalArgumentException("Selecione ao menos um item para remover.");
		}

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			int itensRemovidos = 0;
			int linhasCopia = 0;
			int linhasContagem = 0;
			StringBuilder naoEncontrados = new StringBuilder();

			for (ItemInventario item : itens) {
				Object[] params = parametros(codEmp, dtCopia, dtContagem, item);

				// executeUpdate DO NativeSql NAO DEVOLVE A QUANTIDADE: CONTA ANTES DE APAGAR
				int copia = contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM
						+ "AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1", params);
				int contagens = contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM
						+ "AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1", params);

				if (copia + contagens == 0) {
					naoEncontrados.append("<br>- ").append(item);
					continue;
				}

				executar(jdbc, "DELETE FROM TGFCTE WHERE " + MESMO_ITEM + "AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1", params);
				executar(jdbc, "DELETE FROM TGFCTE WHERE " + MESMO_ITEM + "AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1", params);

				itensRemovidos++;
				linhasCopia += copia;
				linhasContagem += contagens;
			}

			StringBuilder msg = new StringBuilder();
			msg.append(itensRemovidos).append(" item(ns) removido(s) do inventário (cópia ").append(fmt(dtCopia))
					.append(" / contagem ").append(fmt(dtContagem)).append(").<br>")
					.append(linhasCopia).append(" linha(s) apagada(s) da cópia e ")
					.append(linhasContagem).append(" linha(s) apagada(s) das contagens.");
			if (naoEncontrados.length() > 0) {
				msg.append("<br><br>Itens não encontrados no inventário:").append(naoEncontrados);
			}
			return msg.toString();
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	private static Object[] parametros(BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem, ItemInventario item) {
		return new Object[] {
				"CODEMP", codEmp,
				"CODLOCAL", item.codLocal,
				"CODPROD", item.codProd,
				"CODPARC", item.codParc,
				"CONTROLE", item.controle,
				"DTCOPIA", dtCopia,
				"DTCONTAGEM", dtContagem };
	}

}
