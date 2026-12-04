package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.contar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.controleTGFCTE;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fechar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fmt;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.handleException;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toBigDecimal;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toTimestamp;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.vazio;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.sql.NativeSql;
import br.com.sankhya.jape.vo.DynamicVO;
import br.com.sankhya.jape.wrapper.JapeFactory;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO AGRISAN - INCLUI UM PRODUTO QUE NAO ESTAVA NA COPIA ("ADICIONAR PRODUTO NAO LISTADO").
 *
 * O ITEM E GRAVADO EM TODAS AS CONTAGENS JA EXISTENTES DO INVENTARIO (PROPAGACAO): NA CONTAGEM INFORMADA COM A
 * QUANTIDADE CONTADA E NAS DEMAIS COM ZERO. SE AINDA NAO HOUVER CONTAGEM, ELE E GRAVADO NA 1a CONTAGEM.
 * A COPIA NAO E ALTERADA: SEM LINHA NA COPIA, O AJUSTE NATIVO CONFRONTA A CONTAGEM COM ZERO E GERA A ENTRADA.
 *
 * A GRAVACAO E PELA ENTIDADE "ContagemEstoque" (JAPE), PARA PASSAR PELAS VALIDACOES NATIVAS E PELO cteEPJ.
 * A QUANTIDADE E GRAVADA NA UNIDADE PADRAO DO PRODUTO (TGFPRO.CODVOL): QTDEST = QTDESTUNCAD.
 *
 * PARAMETROS:
 *  CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA, OPCIONAL: SEM ELA USA A DATA DA COPIA), CODPROD (INTEIRO),
 *  CODLOCAL (INTEIRO, OPCIONAL: 0), CONTROLE (TEXTO, OPCIONAL), CODPARC (INTEIRO, OPCIONAL: 0),
 *  TIPO (TEXTO, OPCIONAL: P), QTDEST (DECIMAL, OPCIONAL: 0),
 *  NROCONTAGEM (INTEIRO, OBRIGATORIO: CONTAGEM ESCOLHIDA NO DASHBOARD, 1, 2, 3...)
 */
public class incluirItemInventario implements AcaoRotinaJava {

	private static final String MESMO_ITEM = "CODEMP = :CODEMP AND CODLOCAL = :CODLOCAL AND CODPROD = :CODPROD "
			+ "AND CODPARC = :CODPARC AND CONTROLE = :CONTROLE ";

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Object paramContagem = ctx.getParam("DTCONTAGEM");
			Timestamp dtContagem = vazio(paramContagem) ? dtCopia : toTimestamp(paramContagem, "Data da contagem");
			BigDecimal codProd = toBigDecimal(ctx.getParam("CODPROD"), "Produto");
			BigDecimal codLocal = vazio(ctx.getParam("CODLOCAL")) ? BigDecimal.ZERO : toBigDecimal(ctx.getParam("CODLOCAL"), "Local");
			BigDecimal codParc = vazio(ctx.getParam("CODPARC")) ? BigDecimal.ZERO : toBigDecimal(ctx.getParam("CODPARC"), "Parceiro");
			String controle = controleTGFCTE(ctx.getParam("CONTROLE") == null ? null : ctx.getParam("CONTROLE").toString());
			String tipo = vazio(ctx.getParam("TIPO")) ? "P" : ctx.getParam("TIPO").toString().trim();
			// CONTAGEM ESCOLHIDA PELO USUARIO NO DASHBOARD (TABELA DA CONTAGEM ABERTA), ENVIADA COMO PARAMETRO
			int nroContagem = toBigDecimal(ctx.getParam("NROCONTAGEM"), "Contagem").intValue();
			BigDecimal qtd = vazio(ctx.getParam("QTDEST")) ? BigDecimal.ZERO : toBigDecimal(ctx.getParam("QTDEST"), "Quantidade");

			ctx.setMensagemRetorno(incluir(codEmp, dtCopia, dtContagem, codProd, codLocal, controle, codParc, tipo, nroContagem, qtd));
		} catch (Exception e) {
			handleException(e, "incluirItemInventario");
		}
	}

	public static String incluir(BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem, BigDecimal codProd, BigDecimal codLocal,
			String controle, BigDecimal codParc, String tipo, int nroContagem, BigDecimal qtd) throws Exception {
		if (nroContagem < 1) {
			throw new IllegalArgumentException("Informe a contagem (1, 2, 3...).");
		}
		if (qtd.signum() < 0) {
			throw new IllegalArgumentException("A quantidade não pode ser negativa.");
		}

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			DynamicVO produto = JapeFactory.dao("Produto").findByPK(codProd);
			if (produto == null) {
				throw new IllegalStateException("Produto " + codProd + " não encontrado.");
			}
			String codVol = produto.asString("CODVOL");

			Object[] params = new Object[] {
					"CODEMP", codEmp, "CODLOCAL", codLocal, "CODPROD", codProd, "CODPARC", codParc, "CONTROLE", controle,
					"DTCOPIA", dtCopia, "DTCONTAGEM", dtContagem };

			if (contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1", params) == 0) {
				throw new IllegalStateException("Não existe cópia de estoque da empresa " + codEmp + " em " + fmt(dtCopia) + ".");
			}
			inventarioUtil.exigeSemContagemFinal(jdbc, codEmp, dtContagem);
			if (contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM + "AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1", params) > 0
					|| contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE " + MESMO_ITEM + "AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1", params) > 0) {
				throw new IllegalStateException("O " + descricao(codProd, codLocal, controle, codParc)
						+ " já está no inventário. Informe a quantidade na contagem.");
			}

			// CONTAGENS JA EXISTENTES (O ITEM ENTRA COM ZERO NELAS). A CONTAGEM INFORMADA PODE AINDA NAO TER LINHAS
			// (ABERTA PELO "+ CONTAGENS" DA TELA): NESSE CASO ELA PASSA A EXISTIR COM ESTE ITEM.
			List<Integer> sequencias = sequencias(jdbc, codEmp, dtContagem);
			int seqAlvo = nroContagem + 1;
			int maiorSeq = sequencias.isEmpty() ? 1 : sequencias.get(sequencias.size() - 1);
			if (seqAlvo > maiorSeq + 10) {
				throw new IllegalStateException("A " + nroContagem + "ª contagem não pode ser criada: a última contagem de "
						+ fmt(dtContagem) + " é a " + (maiorSeq - 1) + "ª.");
			}
			if (!sequencias.contains(seqAlvo)) {
				sequencias.add(seqAlvo);
				java.util.Collections.sort(sequencias);
			}

			for (Integer seq : sequencias) {
				BigDecimal qtdSeq = seq == seqAlvo ? qtd : BigDecimal.ZERO;
				JapeFactory.dao("ContagemEstoque").create()
						.set("DTCONTAGEM", dtContagem)
						.set("CODEMP", codEmp)
						.set("CODLOCAL", codLocal)
						.set("CODPROD", codProd)
						.set("CONTROLE", controle)
						.set("CODVOL", codVol)
						.set("TIPO", tipo)
						.set("CODPARC", codParc)
						.set("SEQUENCIA", BigDecimal.valueOf(seq))
						.set("QTDEST", qtdSeq)
						.set("QTDESTUNCAD", qtdSeq)
						.save();
			}

			return descricao(codProd, codLocal, controle, codParc) + " incluído no inventário de " + fmt(dtContagem) + ".<br>"
					+ "Quantidade " + qtd.stripTrailingZeros().toPlainString() + " " + codVol + " na " + (seqAlvo - 1) + "ª contagem"
					+ (sequencias.size() > 1 ? " e zero nas outras " + (sequencias.size() - 1) + " contagem(ns)." : ".");
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	private static List<Integer> sequencias(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem) throws Exception {
		List<Integer> lista = new ArrayList<Integer>();
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			query.setNamedParameter("CODEMP", codEmp);
			query.setNamedParameter("DTCONTAGEM", dtContagem);
			query.appendSql("SELECT DISTINCT SEQUENCIA FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1 ORDER BY SEQUENCIA");
			rset = query.executeQuery();
			while (rset.next()) {
				lista.add(rset.getInt("SEQUENCIA"));
			}
			return lista;
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

	private static String descricao(BigDecimal codProd, BigDecimal codLocal, String controle, BigDecimal codParc) {
		return "produto " + codProd + " (local " + codLocal
				+ (" ".equals(controle) ? "" : ", controle " + controle)
				+ (codParc.signum() == 0 ? "" : ", parceiro " + codParc) + ")";
	}

}
