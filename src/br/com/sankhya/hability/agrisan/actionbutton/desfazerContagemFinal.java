package br.com.sankhya.hability.agrisan.actionbutton;

import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.contar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.executar;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.fmt;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.handleException;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toBigDecimal;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.toTimestamp;
import static br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil.vazio;

import java.math.BigDecimal;
import java.sql.Timestamp;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO AGRISAN - DESFAZ A CONTAGEM FINAL DO INVENTARIO (DASHBOARD "CONTAGEM DE ESTOQUE").
 *
 * A CONTAGEM FINAL E A SEQUENCIA COM AD_CONTFINAL PREENCHIDO NA DATA DA CONTAGEM (VER gerarContagemFinal):
 *  - 'S' -> AS LINHAS DELA SAO EXCLUIDAS (SEJA A SEQUENCIA GERADA PELO gerarContagemFinal OU A ULTIMA CONTAGEM DIGITADA
 *    QUE FOI MARCADA COMO FINAL: NOS DOIS CASOS A MARCA E 'S');
 *  - 'M' (SO DADOS ANTIGOS, VERSAO 2026-11-25) -> SO O AD_CONTFINAL E LIMPO (A CONTAGEM CONTINUA).
 * DEPOIS DISSO O INVENTARIO VOLTA A RECEBER QUANTIDADES E PRODUTOS NOVOS E A CONTAGEM FINAL PODE SER GERADA DE NOVO.
 *
 * SO DESFAZ SE A CONTAGEM FINAL FOR A ULTIMA SEQUENCIA DA DATA (NAO HA CONTAGEM DEPOIS DELA).
 * NAO DESFAZ AJUSTE DE ESTOQUE JA GERADO: AS NOTAS CONTINUAM NO SISTEMA.
 *
 * PARAMETROS: CODEMP (INTEIRO), DTCOPIA (DATA), DTCONTAGEM (DATA, OPCIONAL: SEM ELA USA A DATA DA COPIA)
 */
public class desfazerContagemFinal implements AcaoRotinaJava {

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			BigDecimal codEmp = toBigDecimal(ctx.getParam("CODEMP"), "Empresa");
			Timestamp dtCopia = toTimestamp(ctx.getParam("DTCOPIA"), "Data da cópia");
			Object paramContagem = ctx.getParam("DTCONTAGEM");
			Timestamp dtContagem = vazio(paramContagem) ? dtCopia : toTimestamp(paramContagem, "Data da contagem");

			ctx.setMensagemRetorno(desfazer(codEmp, dtContagem));
		} catch (Exception e) {
			handleException(e, "desfazerContagemFinal");
		}
	}

	public static String desfazer(BigDecimal codEmp, Timestamp dtContagem) throws Exception {
		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			Object[] pInv = new Object[] { "CODEMP", codEmp, "DTCONTAGEM", dtContagem };
			int seqFinal = inventarioUtil.sequenciaFinal(jdbc, codEmp, dtContagem);
			if (seqFinal == 0) {
				throw new IllegalStateException("O inventário de " + fmt(dtContagem) + " não tem contagem final.");
			}
			int maiorSeq = contar(jdbc, "SELECT NVL(MAX(SEQUENCIA), 0) FROM TGFCTE WHERE CODEMP = :CODEMP "
					+ "AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA > 1", pInv);
			if (maiorSeq != seqFinal) {
				throw new IllegalStateException("A contagem final (" + (seqFinal - 1) + "ª) não é a última contagem de "
						+ fmt(dtContagem) + " (há a " + (maiorSeq - 1) + "ª). Desfaça pela tela nativa.");
			}

			Object[] pSeq = new Object[] { "CODEMP", codEmp, "DTCONTAGEM", dtContagem, "SEQUENCIA", BigDecimal.valueOf(seqFinal) };
			String filtro = "WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM AND SEQUENCIA = :SEQUENCIA ";
			int geradas = contar(jdbc, "SELECT COUNT(1) FROM TGFCTE " + filtro + "AND AD_CONTFINAL = 'S'", pSeq);
			int linhas = contar(jdbc, "SELECT COUNT(1) FROM TGFCTE " + filtro, pSeq);

			if (geradas > 0) {
				// AD_CONTFINAL = 'S': EXCLUI A SEQUENCIA INTEIRA
				executar(jdbc, "DELETE FROM TGFCTE " + filtro, pSeq);
				return "Contagem final desfeita: a " + (seqFinal - 1) + "ª contagem (sequência " + seqFinal + ") foi excluída ("
						+ linhas + " linha(s)). O inventário de " + fmt(dtContagem) + " voltou a receber quantidades.";
			}
			// MARCA ANTIGA 'M' (CONTAGEM DIGITADA SO MARCADA COMO FINAL): LIMPA A MARCA E MANTEM AS QUANTIDADES
			executar(jdbc, "UPDATE TGFCTE SET AD_CONTFINAL = NULL " + filtro, pSeq);
			return "Contagem final desfeita: a " + (seqFinal - 1) + "ª contagem foi digitada (só estava marcada como final), por isso "
					+ "não foi excluída; a marca foi retirada (" + linhas + " linha(s)). O inventário de " + fmt(dtContagem)
					+ " voltou a receber quantidades.";
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

}
