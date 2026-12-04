package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fechar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fmt;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.handleException;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toBigDecimal;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toTimestamp;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.Timestamp;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.sql.NativeSql;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO AGRISAN - GERA A "CONTAGEM FINAL" (NOVA SEQUENCIA NA TGFCTE) A PARTIR DA CONTAGEM ESCOLHIDA.
 *
 * O AJUSTE DE ESTOQUE NATIVO (mgeinvent@AjusteEstoqueSP.ajustarEstoque) NAO RECEBE O NUMERO DA CONTAGEM:
 * PARA CADA CODEMP/CODLOCAL/CODPROD/CODPARC/CONTROLE ELE USA A MAIOR SEQUENCIA (> 1) DA DATA DA CONTAGEM
 * E CONFRONTA COM A COPIA (SEQUENCIA = 1 NA DATA DA COPIA). VER AjusteEstoqueHelper_queAjuste.sql (mgeinv-model.jar).
 *
 * ESTA ACAO GRAVA UMA SEQUENCIA NOVA (MAIOR SEQUENCIA + 1) COM A FOTO DA CONTAGEM ESCOLHIDA, PARA QUE O AJUSTE
 * NATIVO, CHAMADO EM SEGUIDA COM A MESMA DATA DE COPIA / CONTAGEM, USE ESSA CONTAGEM. AS CONTAGENS ORIGINAIS
 * NAO SAO ALTERADAS.
 *
 * SEQUENCIA NA TGFCTE: COPIA = 1, 1a CONTAGEM = 2, 2a CONTAGEM = 3, ... (CONTAGEM N = SEQUENCIA N + 1)
 *
 * "FOTO DA CONTAGEM N" DE CADA ITEM (MESMA REGRA DO AJUSTE NATIVO, LIMITADA ATE A CONTAGEM N):
 *  1) ITEM CONTADO ATE A CONTAGEM N: COPIA AS LINHAS DA MAIOR SEQUENCIA ENTRE 2 E N + 1;
 *  2) ITEM CONTADO SO DEPOIS DA CONTAGEM N E QUE ESTA NA COPIA: REPETE A COPIA (DIFERENCA ZERO, SEM AJUSTE);
 *  3) ITEM CONTADO SO DEPOIS DA CONTAGEM N E QUE NAO ESTA NA COPIA: GRAVA ZERO (DIFERENCA ZERO, SEM AJUSTE).
 * ITENS DA COPIA SEM NENHUMA CONTAGEM CONTINUAM FORA (SAO TRATADOS PELO "GERAR ZERO" NATIVO, COMO HOJE).
 *
 * PARAMETROS DA ACAO (BOTAO SEM LINHAS OU ActionButtonsSP.executeJava A PARTIR DO DASHBOARD):
 *  CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA), NROCONTAGEM (INTEIRO: 1, 2, 3...)
 *
 * OS INSERTS SAO NATIVOS (COMO O "GERAR ZERO" NATIVO); O cteEPJ NAO E DISPARADO, POR ISSO O AD_QTDESTUN
 * E COPIADO JUNTO COM QTDEST / QTDESTUNCAD.
 *
 * AS LINHAS DA CONTAGEM FINAL FICAM COM AD_CONTFINAL = 'S' (CAMPO ADICIONAL DA TGFCTE). SE A CONTAGEM ESCOLHIDA JA
 * FOR A ULTIMA, NADA E COPIADO: SO AS LINHAS DELA SAO MARCADAS COM 'S'. O desfazerContagemFinal EXCLUI A CONTAGEM 'S'. SO PODE HAVER UMA CONTAGEM FINAL POR INVENTARIO, E
 * DEPOIS DELA O gravarContagemItens / incluirItemInventario RECUSAM NOVAS QUANTIDADES.
 */
public class gerarContagemFinal implements AcaoRotinaJava {

	// CHAVE USADA PELO AJUSTE NATIVO PARA ESCOLHER A MAIOR SEQUENCIA (SEM CODVOL / TIPO)
	private static final String MESMO_ITEM_X_C = "X.CODEMP = C.CODEMP AND X.DTCONTAGEM = C.DTCONTAGEM AND X.CODLOCAL = C.CODLOCAL "
			+ "AND X.CODPROD = C.CODPROD AND X.CODPARC = C.CODPARC AND X.CONTROLE = C.CONTROLE ";

	// AD_CONTFINAL = 'S' MARCA AS LINHAS DA CONTAGEM FINAL (CAMPO ADICIONAL DA TGFCTE, S/N)
	private static final String CAMPOS_INSERT = "INSERT INTO TGFCTE (DTCONTAGEM, CODEMP, CODLOCAL, CODPROD, CONTROLE, CODVOL, TIPO, CODPARC, "
			+ "SEQUENCIA, QTDEST, QTDESTUNCAD, AD_QTDESTUN, DTVAL, DTFABRICACAO, NUIVT, AD_CONTFINAL) ";

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Timestamp dtContagem = toTimestamp(ctx.getParam("DTCONTAGEM"), "Data da contagem");
			BigDecimal nroContagem = toBigDecimal(ctx.getParam("NROCONTAGEM"), "Contagem oficial");

			ctx.setMensagemRetorno(gerar(codEmp, dtCopia, dtContagem, nroContagem.intValue()));
		} catch (Exception e) {
			handleException(e, "gerarContagemFinal");
		}
	}

	/**
	 * GRAVA A SEQUENCIA FINAL E DEVOLVE O RESUMO. TODAS AS GRAVACOES USAM A MESMA SESSAO JDBC (MESMA TRANSACAO DA ACAO).
	 */
	public static String gerar(BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem, int nroContagem) throws Exception {
		if (nroContagem < 1) {
			throw new IllegalArgumentException("Informe a contagem oficial (1, 2, 3...).");
		}
		int seqOficial = nroContagem + 1;

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			if (!existeCopia(jdbc, codEmp, dtCopia)) {
				throw new IllegalStateException("Não existe cópia de estoque da empresa " + codEmp + " em " + fmt(dtCopia) + ".");
			}
			if (!existeSequencia(jdbc, codEmp, dtContagem, seqOficial)) {
				throw new IllegalStateException("Não existe a " + nroContagem + "ª contagem da empresa " + codEmp + " em " + fmt(dtContagem) + ".");
			}

			// UMA CONTAGEM FINAL POR INVENTARIO: A ULTIMA CONTAGEM E SEMPRE A FINAL
			int seqFinalExistente = inventarioUtil.sequenciaFinal(jdbc, codEmp, dtContagem);
			if (seqFinalExistente > 0) {
				throw new IllegalStateException("O inventário de " + fmt(dtContagem) + " já tem a contagem final ("
						+ (seqFinalExistente - 1) + "ª contagem, sequência " + seqFinalExistente + ").");
			}

			int maiorSeq = maiorSequencia(jdbc, codEmp, dtContagem);
			if (maiorSeq == seqOficial) {
				// A CONTAGEM ESCOLHIDA JA E A ULTIMA: O AJUSTE NATIVO JA USA ELA; SO MARCA AS LINHAS DELA COMO FINAIS ('S')
				inventarioUtil.executar(jdbc, "UPDATE TGFCTE SET AD_CONTFINAL = 'S' WHERE CODEMP = :CODEMP "
						+ "AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA = :SEQUENCIA",
						"CODEMP", codEmp, "DTCONTAGEM", dtContagem, "SEQUENCIA", BigDecimal.valueOf(seqOficial));
				int linhas = contarSequencia(jdbc, codEmp, dtContagem, seqOficial);
				return "A " + nroContagem + "ª contagem já é a última de " + fmt(dtContagem) + " e foi marcada como contagem final ("
						+ linhas + " linha(s)). O ajuste de estoque vai usá-la.";
			}
			int seqFinal = maiorSeq + 1;

			// executeUpdate DO NativeSql NAO DEVOLVE A QUANTIDADE: CONTA AS LINHAS DA SEQUENCIA FINAL APOS CADA INSERT
			executar(jdbc, sqlContadosAteN(), codEmp, dtCopia, dtContagem, seqOficial, seqFinal);
			int contados = contarSequencia(jdbc, codEmp, dtContagem, seqFinal);
			executar(jdbc, sqlNaoContadosNaCopia(), codEmp, dtCopia, dtContagem, seqOficial, seqFinal);
			int daCopia = contarSequencia(jdbc, codEmp, dtContagem, seqFinal) - contados;
			executar(jdbc, sqlNaoContadosForaDaCopia(), codEmp, dtCopia, dtContagem, seqOficial, seqFinal);
			int zerados = contarSequencia(jdbc, codEmp, dtContagem, seqFinal) - contados - daCopia;

			return "Contagem final gerada como " + (seqFinal - 1) + "ª contagem (sequência " + seqFinal + "), igual à "
					+ nroContagem + "ª contagem.<br>"
					+ contados + " linha(s) copiadas da " + nroContagem + "ª contagem.<br>"
					+ daCopia + " linha(s) de itens contados só depois da " + nroContagem + "ª contagem, mantidas iguais à cópia.<br>"
					+ zerados + " linha(s) de itens fora da cópia contados só depois da " + nroContagem + "ª contagem, gravadas com zero.";
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	// 1) ITEM CONTADO ATE A CONTAGEM N: LINHAS DA MAIOR SEQUENCIA ENTRE 2 E N + 1
	private static String sqlContadosAteN() {
		return CAMPOS_INSERT
				+ "SELECT C.DTCONTAGEM, C.CODEMP, C.CODLOCAL, C.CODPROD, C.CONTROLE, C.CODVOL, C.TIPO, C.CODPARC, "
				+ "       :SEQFINAL, C.QTDEST, C.QTDESTUNCAD, C.AD_QTDESTUN, C.DTVAL, C.DTFABRICACAO, C.NUIVT, 'S' "
				+ "FROM TGFCTE C "
				+ "WHERE C.CODEMP = :CODEMP "
				+ "  AND C.DTCONTAGEM = :DTCONTAGEM "
				+ "  AND C.SEQUENCIA = (SELECT MAX(X.SEQUENCIA) FROM TGFCTE X "
				+ "                     WHERE " + MESMO_ITEM_X_C
				+ "                       AND X.SEQUENCIA BETWEEN 2 AND :SEQOFICIAL) ";
	}

	// 2) ITEM CONTADO SO DEPOIS DA CONTAGEM N E QUE ESTA NA COPIA: REPETE AS LINHAS DA COPIA
	private static String sqlNaoContadosNaCopia() {
		return CAMPOS_INSERT
				+ "SELECT :DTCONTAGEM, C.CODEMP, C.CODLOCAL, C.CODPROD, C.CONTROLE, C.CODVOL, C.TIPO, C.CODPARC, "
				+ "       :SEQFINAL, C.QTDEST, C.QTDESTUNCAD, C.AD_QTDESTUN, C.DTVAL, C.DTFABRICACAO, C.NUIVT, 'S' "
				+ "FROM TGFCTE C "
				+ "WHERE C.CODEMP = :CODEMP "
				+ "  AND C.DTCONTAGEM = :DTCOPIA "
				+ "  AND C.SEQUENCIA = 1 "
				+ "  AND EXISTS (SELECT 1 FROM TGFCTE X "
				+ "              WHERE X.CODEMP = C.CODEMP AND X.DTCONTAGEM = :DTCONTAGEM AND X.CODLOCAL = C.CODLOCAL "
				+ "                AND X.CODPROD = C.CODPROD AND X.CODPARC = C.CODPARC AND X.CONTROLE = C.CONTROLE "
				+ "                AND X.SEQUENCIA > :SEQOFICIAL AND X.SEQUENCIA < :SEQFINAL) "
				+ "  AND NOT EXISTS (SELECT 1 FROM TGFCTE X "
				+ "                  WHERE X.CODEMP = C.CODEMP AND X.DTCONTAGEM = :DTCONTAGEM AND X.CODLOCAL = C.CODLOCAL "
				+ "                    AND X.CODPROD = C.CODPROD AND X.CODPARC = C.CODPARC AND X.CONTROLE = C.CONTROLE "
				+ "                    AND X.SEQUENCIA BETWEEN 2 AND :SEQOFICIAL) ";
	}

	// 3) ITEM CONTADO SO DEPOIS DA CONTAGEM N E FORA DA COPIA: ZERO (COPIA ZERO X CONTAGEM ZERO = SEM AJUSTE)
	private static String sqlNaoContadosForaDaCopia() {
		return CAMPOS_INSERT
				+ "SELECT C.DTCONTAGEM, C.CODEMP, C.CODLOCAL, C.CODPROD, C.CONTROLE, C.CODVOL, C.TIPO, C.CODPARC, "
				+ "       :SEQFINAL, 0, 0, 0, C.DTVAL, C.DTFABRICACAO, C.NUIVT, 'S' "
				+ "FROM TGFCTE C "
				+ "WHERE C.CODEMP = :CODEMP "
				+ "  AND C.DTCONTAGEM = :DTCONTAGEM "
				+ "  AND C.SEQUENCIA = (SELECT MAX(X.SEQUENCIA) FROM TGFCTE X "
				+ "                     WHERE " + MESMO_ITEM_X_C
				+ "                       AND X.SEQUENCIA > :SEQOFICIAL AND X.SEQUENCIA < :SEQFINAL) "
				+ "  AND NOT EXISTS (SELECT 1 FROM TGFCTE X "
				+ "                  WHERE " + MESMO_ITEM_X_C
				+ "                    AND X.SEQUENCIA BETWEEN 2 AND :SEQOFICIAL) "
				+ "  AND NOT EXISTS (SELECT 1 FROM TGFCTE P "
				+ "                  WHERE P.CODEMP = C.CODEMP AND P.DTCONTAGEM = :DTCOPIA AND P.SEQUENCIA = 1 "
				+ "                    AND P.CODLOCAL = C.CODLOCAL AND P.CODPROD = C.CODPROD "
				+ "                    AND P.CODPARC = C.CODPARC AND P.CONTROLE = C.CONTROLE) ";
	}

	private static void executar(JdbcWrapper jdbc, String sql, BigDecimal codEmp, Timestamp dtCopia, Timestamp dtContagem,
			int seqOficial, int seqFinal) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		query.setNamedParameter("CODEMP", codEmp);
		query.setNamedParameter("DTCOPIA", dtCopia);
		query.setNamedParameter("DTCONTAGEM", dtContagem);
		query.setNamedParameter("SEQOFICIAL", BigDecimal.valueOf(seqOficial));
		query.setNamedParameter("SEQFINAL", BigDecimal.valueOf(seqFinal));
		query.appendSql(sql);
		try {
			query.executeUpdate();
		} finally {
			NativeSql.releaseResources(query);
		}
	}

	private static int contarSequencia(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem, int sequencia) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			query.setNamedParameter("CODEMP", codEmp);
			query.setNamedParameter("DTCONTAGEM", dtContagem);
			query.setNamedParameter("SEQUENCIA", BigDecimal.valueOf(sequencia));
			query.appendSql("SELECT COUNT(1) AS QTD FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA = :SEQUENCIA");
			rset = query.executeQuery();
			return rset.next() ? rset.getInt("QTD") : 0;
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

	private static boolean existeCopia(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtCopia) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			query.setNamedParameter("CODEMP", codEmp);
			query.setNamedParameter("DTCOPIA", dtCopia);
			query.appendSql("SELECT 1 FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1 AND ROWNUM = 1");
			rset = query.executeQuery();
			return rset.next();
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

	private static boolean existeSequencia(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem, int sequencia) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			query.setNamedParameter("CODEMP", codEmp);
			query.setNamedParameter("DTCONTAGEM", dtContagem);
			query.setNamedParameter("SEQUENCIA", BigDecimal.valueOf(sequencia));
			query.appendSql("SELECT 1 FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA = :SEQUENCIA AND ROWNUM = 1");
			rset = query.executeQuery();
			return rset.next();
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

	private static int maiorSequencia(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			query.setNamedParameter("CODEMP", codEmp);
			query.setNamedParameter("DTCONTAGEM", dtContagem);
			query.appendSql("SELECT NVL(MAX(SEQUENCIA), 0) AS MAIORSEQ FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1");
			rset = query.executeQuery();
			return rset.next() ? rset.getInt("MAIORSEQ") : 0;
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

}
