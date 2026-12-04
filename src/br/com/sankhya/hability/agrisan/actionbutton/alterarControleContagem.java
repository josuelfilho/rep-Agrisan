package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.contar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.controleTGFCTE;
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
 * INVENTARIO AGRISAN - ALTERA O CONTROLE (LOTE) DE ITENS NAS CONTAGENS (DASHBOARD "CONTAGEM DE ESTOQUE").
 *
 * EX.: PRODUTO COM CONTROLE DE LOTE CONTADO SEM LOTE; O AJUSTE NATIVO FALHA NA NOTA ("LOTE DO PRODUTO ... DEVE SER
 * INFORMADO"). O USUARIO INFORMA O LOTE NA TELA E ESTA ACAO TROCA O CONTROLE DAS LINHAS DO ITEM EM TODAS AS
 * CONTAGENS (SEQUENCIA > 1 NA DATA DA CONTAGEM), INCLUSIVE A CONTAGEM FINAL (NAO MUDA QUANTIDADES).
 * A COPIA (SEQUENCIA 1) NAO E ALTERADA: ELA E A FOTO DO ESTOQUE DO SISTEMA.
 *
 * CONTROLE FAZ PARTE DA PK DA TGFCTE: A TROCA E RECUSADA SE O ITEM DE DESTINO (MESMO LOCAL/PRODUTO/PARCEIRO COM O
 * CONTROLE NOVO) JA TIVER LINHAS NAS CONTAGENS. UPDATE NATIVO (A CHAVE NAO PODE SER ALTERADA PELA ENTIDADE).
 *
 * PARAMETROS:
 *  CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA, OPCIONAL: SEM ELA USA A DATA DA COPIA),
 *  ITENS (TEXTO): CODLOCAL|CODPROD|CONTROLE_ATUAL|CODPARC|CONTROLE_NOVO SEPARADOS POR ";" (CONTROLE VAZIO = SEM CONTROLE)
 */
public class alterarControleContagem implements AcaoRotinaJava {

	private static final String MESMO_ITEM = "CODEMP = :CODEMP AND CODLOCAL = :CODLOCAL AND CODPROD = :CODPROD "
			+ "AND CODPARC = :CODPARC AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1 ";

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Object paramContagem = ctx.getParam("DTCONTAGEM");
			Timestamp dtContagem = vazio(paramContagem) ? dtCopia : toTimestamp(paramContagem, "Data da contagem");
			List<ItemInventario> itens = lerItens(ctx.getParam("ITENS"));

			ctx.setMensagemRetorno(alterar(codEmp, dtContagem, itens));
		} catch (Exception e) {
			handleException(e, "alterarControleContagem");
		}
	}

	public static String alterar(BigDecimal codEmp, Timestamp dtContagem, List<ItemInventario> itens) throws Exception {
		if (itens.isEmpty()) {
			throw new IllegalArgumentException("Nenhum controle para alterar.");
		}

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			int itensAlterados = 0, linhas = 0;
			for (ItemInventario item : itens) {
				// 5o CAMPO DO ITEM = CONTROLE NOVO (VAZIO = SEM CONTROLE)
				String novo = controleTGFCTE(item.quantidade);
				if (novo.length() > 17) {
					throw new IllegalArgumentException("O controle \"" + novo + "\" do " + item + " tem mais de 17 caracteres.");
				}
				if (novo.equals(item.controle)) {
					continue;
				}
				Object[] atual = params(codEmp, dtContagem, item, item.controle, novo);

				int qtd = contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM + "AND CONTROLE = :CONTROLE", atual);
				if (qtd == 0) {
					throw new IllegalStateException("O " + item + " não tem contagem em " + fmt(dtContagem)
							+ ". Informe a quantidade antes de alterar o controle.");
				}
				if (contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM + "AND CONTROLE = :NOVO", atual) > 0) {
					throw new IllegalStateException("Já existe contagem do produto " + item.codProd + " no local " + item.codLocal
							+ " com o controle \"" + novo.trim() + "\". Ajuste as quantidades desse item em vez de trocar o controle.");
				}

				executar(jdbc, "UPDATE TGFCTE SET CONTROLE = :NOVO WHERE " + MESMO_ITEM + "AND CONTROLE = :CONTROLE", atual);
				itensAlterados++;
				linhas += qtd;
			}

			return itensAlterados + " item(ns) com o controle alterado nas contagens de " + fmt(dtContagem) + " (" + linhas
					+ " linha(s)). A cópia de estoque não foi alterada.";
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	private static Object[] params(BigDecimal codEmp, Timestamp dtContagem, ItemInventario item, String controle, String novo) {
		return new Object[] {
				"CODEMP", codEmp, "CODLOCAL", item.codLocal, "CODPROD", item.codProd, "CODPARC", item.codParc,
				"DTCONTAGEM", dtContagem, "CONTROLE", controle, "NOVO", novo };
	}

}
