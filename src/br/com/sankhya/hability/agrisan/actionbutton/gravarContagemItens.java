package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.contar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fmt;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.handleException;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.lerItens;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toBigDecimal;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toTimestamp;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.vazio;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.Collection;
import java.util.List;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.ItemInventario;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.vo.DynamicVO;
import br.com.sankhya.jape.wrapper.JapeFactory;
import br.com.sankhya.jape.wrapper.JapeWrapper;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO AGRISAN - GRAVA AS QUANTIDADES DIGITADAS NA TELA DE CONTAGEM (DASHBOARD) EM UMA CONTAGEM.
 *
 * PARA CADA ITEM, NA SEQUENCIA DA CONTAGEM (CONTAGEM N = SEQUENCIA N + 1), NA DATA DA CONTAGEM:
 *  - QUANTIDADE INFORMADA E O ITEM JA TEM LINHA NESSA CONTAGEM: ATUALIZA QTDEST / QTDESTUNCAD;
 *  - QUANTIDADE INFORMADA E O ITEM AINDA NAO TEM LINHA NESSA CONTAGEM: CRIA A LINHA (TIPO, DTVAL E DTFABRICACAO
 *    DA LINHA MAIS RECENTE DO ITEM NA COPIA / CONTAGENS);
 *  - QUANTIDADE VAZIA: APAGA A LINHA DO ITEM NESSA CONTAGEM (VOLTA A VALER A CONTAGEM ANTERIOR, COMO NA TELA NATIVA).
 * SO ACEITA ITENS QUE JA ESTAO NO INVENTARIO (COPIA OU ALGUMA CONTAGEM): PRODUTO NOVO ENTRA PELO incluirItemInventario.
 * A QUANTIDADE E NA UNIDADE PADRAO DO PRODUTO (TGFPRO.CODVOL): QTDEST = QTDESTUNCAD.
 * A GRAVACAO E PELA ENTIDADE "ContagemEstoque" (JAPE): PASSA PELAS VALIDACOES NATIVAS E PELO cteEPJ.
 *
 * PARAMETROS:
 *  CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA, OPCIONAL: SEM ELA USA A DATA DA COPIA),
 *  NROCONTAGEM (INTEIRO: 1, 2, 3...; PODE SER A PROXIMA CONTAGEM, QUE E CRIADA NA 1a GRAVACAO),
 *  ITENS (TEXTO): CODLOCAL|CODPROD|CONTROLE|CODPARC|QTD SEPARADOS POR ";" (QTD COM PONTO DECIMAL; VAZIA = APAGAR)
 */
public class gravarContagemItens implements AcaoRotinaJava {

	// QUANTAS CONTAGENS NOVAS ALEM DA ULTIMA GRAVADA A TELA PODE ABRIR DE UMA VEZ (MESMO LIMITE DO DASHBOARD)
	private static final int MAX_CONTAGENS_NOVAS = 10;

	private static final String MESMO_ITEM ="CODEMP = ? AND CODLOCAL = ? AND CODPROD = ? AND CODPARC = ? AND CONTROLE = ? ";

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Object paramContagem = ctx.getParam("DTCONTAGEM");
			Timestamp dtContagem = vazio(paramContagem) ? dtCopia : toTimestamp(paramContagem, "Data da contagem");
			int nroContagem = toBigDecimal(ctx.getParam("NROCONTAGEM"), "Contagem").intValue();
			List<ItemInventario> itens = lerItens(ctx.getParam("ITENS"));

			ctx.setMensagemRetorno(gravar(codEmp, dtCopia, dtContagem, nroContagem, itens));
		} catch (Exception e) {
			handleException(e, "gravarContagemItens");
		}
	}

	public static String gravar(BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem, int nroContagem, List<ItemInventario> itens)
			throws Exception {
		if (nroContagem < 1) {
			throw new IllegalArgumentException("Informe a contagem (1, 2, 3...).");
		}
		if (itens.isEmpty()) {
			throw new IllegalArgumentException("Nenhuma quantidade para gravar.");
		}
		BigDecimal seq = BigDecimal.valueOf(nroContagem + 1);

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			Object[] pInv = new Object[] { "CODEMP", codEmp, "DTCOPIA", dtCopia, "DTCONTAGEM", dtContagem };
			if (contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1", pInv) == 0) {
				throw new IllegalStateException("Não existe cópia de estoque da empresa " + codEmp + " em " + fmt(dtCopia) + ".");
			}
			inventarioUtil.exigeSemContagemFinal(jdbc, codEmp, dtContagem);
			// CONTAGENS NOVAS: A TELA PODE ABRIR VARIAS DE UMA VEZ (BOTAO "+ CONTAGENS"); A CONTAGEM PASSA A EXISTIR NA 1a
			// GRAVACAO, MESMO QUE UMA ANTERIOR AINDA ESTEJA VAZIA (SEM LINHAS = VALE A CONTAGEM ANTERIOR, COMO NO AJUSTE).
			int maiorSeq = contar(jdbc, "SELECT NVL(MAX(SEQUENCIA), 1) FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1", pInv);
			if (seq.intValue() > maiorSeq + MAX_CONTAGENS_NOVAS) {
				throw new IllegalStateException("A " + nroContagem + "ª contagem não pode ser criada: a última contagem de "
						+ fmt(dtContagem) + " é a " + (maiorSeq - 1) + "ª (limite de " + MAX_CONTAGENS_NOVAS + " contagens novas de uma vez).");
			}

			JapeWrapper dao = JapeFactory.dao("ContagemEstoque");
			int criados = 0, alterados = 0, apagados = 0;

			for (ItemInventario item : itens) {
				Object[] chave = new Object[] { codEmp, item.codLocal, item.codProd, item.codParc, item.controle };
				Collection<DynamicVO> linhas = dao.find(MESMO_ITEM + "AND DTCONTAGEM = ? AND SEQUENCIA = ?",
						concat(chave, dtContagem, seq));

				if (item.quantidade == null) {
					for (DynamicVO linha : linhas) {
						dao.delete(linha.getPrimaryKey());
						apagados++;
					}
					continue;
				}

				BigDecimal qtd = toBigDecimal(item.quantidade, "Quantidade do " + item);
				if (qtd.signum() < 0) {
					throw new IllegalArgumentException("Quantidade negativa no " + item + ".");
				}
				DynamicVO produto = JapeFactory.dao("Produto").findByPK(item.codProd);
				if (produto == null) {
					throw new IllegalStateException("Produto " + item.codProd + " não encontrado.");
				}
				String codVol = produto.asString("CODVOL");

				if (!linhas.isEmpty()) {
					if (linhas.size() > 1 || !codVol.equals(linhas.iterator().next().asString("CODVOL"))) {
						throw new IllegalStateException("O " + item + " foi contado em outra unidade na " + nroContagem
								+ "ª contagem. Corrija pela tela nativa de Contagem de Estoque.");
					}
					dao.prepareToUpdate(linhas.iterator().next())
							.set("QTDEST", qtd)
							.set("QTDESTUNCAD", qtd)
							.update();
					alterados++;
					continue;
				}

				DynamicVO ref = referencia(dao, chave, dtCopia, dtContagem);
				if (ref == null) {
					throw new IllegalStateException("O " + item + " não está no inventário. Use \"Adicionar produto\".");
				}
				dao.create()
						.set("DTCONTAGEM", dtContagem)
						.set("CODEMP", codEmp)
						.set("CODLOCAL", item.codLocal)
						.set("CODPROD", item.codProd)
						.set("CONTROLE", item.controle)
						.set("CODVOL", codVol)
						.set("TIPO", ref.asString("TIPO") == null ? "P" : ref.asString("TIPO"))
						.set("CODPARC", item.codParc)
						.set("SEQUENCIA", seq)
						.set("QTDEST", qtd)
						.set("QTDESTUNCAD", qtd)
						.set("DTVAL", ref.asTimestamp("DTVAL"))
						.set("DTFABRICACAO", ref.asTimestamp("DTFABRICACAO"))
						.save();
				criados++;
			}

			return nroContagem + "ª contagem de " + fmt(dtContagem) + " gravada: " + criados + " item(ns) incluído(s), "
					+ alterados + " alterado(s) e " + apagados + " linha(s) apagada(s).";
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	/** LINHA MAIS RECENTE DO ITEM: ULTIMA CONTAGEM (SEQUENCIA > 1) OU, SE NAO HOUVER, A COPIA. */
	private static DynamicVO referencia(JapeWrapper dao, Object[] chave, Timestamp dtCopia, Timestamp dtContagem) throws Exception {
		DynamicVO ref = null;
		for (DynamicVO vo : dao.find(MESMO_ITEM + "AND DTCONTAGEM = ? AND SEQUENCIA > 1", concat(chave, dtContagem))) {
			if (ref == null || vo.asInt("SEQUENCIA") > ref.asInt("SEQUENCIA")) {
				ref = vo;
			}
		}
		if (ref == null) {
			// A COPIA PODE TER MAIS DE UMA LINHA DO ITEM (CODVOL / TIPO): QUALQUER UMA SERVE DE REFERENCIA
			for (DynamicVO vo : dao.find(MESMO_ITEM + "AND DTCONTAGEM = ? AND SEQUENCIA = 1", concat(chave, dtCopia))) {
				return vo;
			}
		}
		return ref;
	}

	private static Object[] concat(Object[] a, Object... b) {
		Object[] r = new Object[a.length + b.length];
		System.arraycopy(a, 0, r, 0, a.length);
		System.arraycopy(b, 0, r, a.length, b.length);
		return r;
	}

}
