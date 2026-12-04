package br.com.sankhya.hability.agrisan.jobs;

import java.io.PrintWriter;
import java.io.StringWriter;
import java.math.BigDecimal;
import java.sql.Timestamp;
import java.util.List;
import java.util.Map;

import org.cuckoo.core.ScheduledAction;
import org.cuckoo.core.ScheduledActionContext;

import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil.Agenda;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil.DiaInventario;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.wrapper.JapeFactory;
import br.com.sankhya.jape.wrapper.JapeWrapper;
import br.com.sankhya.modelcore.auth.AuthenticationInfo;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;
import br.com.sankhya.modelcore.util.SPBeanUtils;
import br.com.sankhya.ws.ServiceContext;

/*JOB: INVENTARIO DIARIO - GERA A COPIA DE ESTOQUE (TGFCTE, SEQUENCIA 1) DOS PRODUTOS QUE GIRARAM NO DIA ANTERIOR,
  PARA CADA EMPRESA DA PREFERENCIA AD_INVDIAEMP. AGENDAR NO INICIO DO DIA, ANTES DE QUALQUER MOVIMENTACAO (EX.: 05:00):
  A COPIA E A FOTO DO ESTOQUE (TGFEST) NO MOMENTO EM QUE O JOB RODA.
  - DATAS PELA AGENDA (inventarioDiarioUtil): TERCA A SEXTA = COPIA DE ONTEM, CONTAGEM HOJE; SEGUNDA E DIA SEGUINTE A
    FERIADO = COPIA E CONTAGEM HOJE. DIA SEM TRABALHO (FIM DE SEMANA / FERIADO): NAO FAZ NADA.
  - PRODUTOS: MOVIMENTARAM ESTOQUE (TGFITE.ATUALESTOQUE <> 0) DO ULTIMO DIA DE TRABALHO ATE ONTEM.
  - LINHAS: TODAS AS LINHAS DA TGFEST DESSES PRODUTOS NA EMPRESA COM ESTOQUE <> 0, MAIS AS ZERADAS QUE TIVERAM
    MOVIMENTO NO PERIODO (MESMO LOCAL E CONTROLE), PARA O ITEM ZERADO TAMBEM SER CONFERIDO.
  - A 1a CONTAGEM NAO E CRIADA: ELA PASSA A EXISTIR QUANDO O CONTADOR GRAVA NO DASHBOARD (ASSIM O "NAO CONTADOS" E A
    TRAVA SABEM QUEM AINDA FALTA CONTAR).
  - JA EXISTE COPIA DA EMPRESA NA DATA: NAO GERA DE NOVO. ERRO NO MEIO: APAGA A COPIA PARCIAL DA EMPRESA.
  - GRAVA PELA ENTIDADE ContagemEstoque (VALIDACOES NATIVAS), COMO O gravarContagemItens.*/
public class inventarioDiarioCopiaJob implements ScheduledAction {

	@Override
	public void onTime(ScheduledActionContext ctx) {
		ServiceContext sc = new ServiceContext(null);
		sc.setAutentication(AuthenticationInfo.getCurrent());
		sc.makeCurrent();
		try {
			SPBeanUtils.setupContext(sc);
		} catch (Exception e) {
			e.printStackTrace();
		}
		try {
			ctx.info(executar(inventarioDiarioUtil.hoje()));
		} catch (Exception e) {
			handleException(e, "onTime");
			ctx.log("Erro: " + e.getMessage());
		}
	}

	/** GERA AS COPIAS DO DIA E DEVOLVE O RESUMO (UMA LINHA POR EMPRESA). */
	public static String executar(Timestamp dia) throws Exception {
		Agenda agenda = inventarioDiarioUtil.agenda();
		DiaInventario inv = agenda.diaInventario(dia);
		if (inv == null) {
			return "Inventário diário: " + inventarioDiarioUtil.fmt(dia) + " não é dia de trabalho (" + agenda.regime + " / feriados). Nada gerado.";
		}
		List<BigDecimal> empresas = inventarioDiarioUtil.empresas();
		if (empresas.isEmpty()) {
			return "Inventário diário: preferência " + inventarioDiarioUtil.PREF_EMPRESAS + " sem empresas. Nada gerado.";
		}
		StringBuilder msg = new StringBuilder("Inventário diário: " + inv + ".");
		for (BigDecimal codEmp : empresas) {
			try {
				msg.append(" | Emp ").append(codEmp).append(": ").append(copiarEmpresa(codEmp, inv));
			} catch (Exception e) {
				handleException(e, "copiarEmpresa " + codEmp);
				msg.append(" | Emp ").append(codEmp).append(": ERRO ").append(e.getMessage());
			}
		}
		return msg.toString();
	}

	private static String copiarEmpresa(BigDecimal codEmp, DiaInventario inv) throws Exception {
		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		int criadas = 0;
		try {
			hnd = JapeSession.open();
			hnd.setCanTimeout(false);
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();

			if (inventarioUtil.contar(jdbc, "SELECT COUNT(1) FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DT AND SEQUENCIA = 1",
					"CODEMP", codEmp, "DT", inv.dtCopia) > 0) {
				return "cópia de " + inventarioDiarioUtil.fmt(inv.dtCopia) + " já existe (não gerada de novo)";
			}

			List<Map<String, Object>> linhas = inventarioDiarioUtil.linhas(jdbc,
					"SELECT EST.CODLOCAL, EST.CODPROD, EST.CONTROLE, EST.CODPARC, EST.TIPO, PRO.CODVOL, EST.ESTOQUE,"
					+ "       EST.DTVAL, EST.DTFABRICACAO\n"
					+ "  FROM TGFEST EST INNER JOIN TGFPRO PRO ON PRO.CODPROD = EST.CODPROD\n"
					+ " WHERE EST.CODEMP = :CODEMP\n"
					+ "   AND EST.CODPROD IN (" + inventarioDiarioUtil.SQL_MOVIMENTO + ")\n"
					+ "   AND (EST.ESTOQUE <> 0 OR EXISTS (" + inventarioDiarioUtil.SQL_MOVIMENTO
					+ "        AND ITM.CODPROD = EST.CODPROD AND ITM.CODLOCALORIG = EST.CODLOCAL AND NVL(ITM.CONTROLE, ' ') = EST.CONTROLE))\n"
					+ " ORDER BY EST.CODPROD, EST.CODLOCAL, EST.CONTROLE",
					"CODEMP", codEmp, "INI", inv.inicioMovimento, "FIM", inv.dtContagem);
			if (linhas.isEmpty()) {
				return "sem produtos movimentados de " + inventarioDiarioUtil.fmt(inv.inicioMovimento) + " a ontem (sem cópia)";
			}

			JapeWrapper dao = JapeFactory.dao("ContagemEstoque");
			java.util.Set<Object> produtos = new java.util.HashSet<Object>();
			try {
				for (Map<String, Object> l : linhas) {
					BigDecimal qtd = inventarioDiarioUtil.bd(l.get("ESTOQUE"));
					dao.create()
							.set("DTCONTAGEM", inv.dtCopia)
							.set("CODEMP", codEmp)
							.set("CODLOCAL", inventarioDiarioUtil.bd(l.get("CODLOCAL")))
							.set("CODPROD", inventarioDiarioUtil.bd(l.get("CODPROD")))
							.set("CONTROLE", inventarioUtil.controleTGFCTE((String) l.get("CONTROLE")))
							.set("CODVOL", l.get("CODVOL"))
							.set("TIPO", l.get("TIPO") == null ? "P" : l.get("TIPO"))
							.set("CODPARC", inventarioDiarioUtil.bd(l.get("CODPARC")))
							.set("SEQUENCIA", BigDecimal.ONE)
							.set("QTDEST", qtd)
							.set("QTDESTUNCAD", qtd)
							.set("DTVAL", l.get("DTVAL"))
							.set("DTFABRICACAO", l.get("DTFABRICACAO"))
							.save();
					criadas++;
					produtos.add(l.get("CODPROD"));
				}
			} catch (Exception e) {
				// NAO DEIXA COPIA PELA METADE: O JOB DO DIA SEGUINTE (OU UMA NOVA EXECUCAO) GERA DE NOVO
				inventarioUtil.executar(jdbc, "DELETE FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DT AND SEQUENCIA = 1",
						"CODEMP", codEmp, "DT", inv.dtCopia);
				throw new IllegalStateException("falha na linha " + (criadas + 1) + " (cópia parcial apagada): " + e.getMessage(), e);
			}
			return "cópia de " + inventarioDiarioUtil.fmt(inv.dtCopia) + " gerada com " + criadas + " linha(s) / "
					+ produtos.size() + " produto(s); contagem em " + inventarioDiarioUtil.fmt(inv.dtContagem);
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
	}

	private static void handleException(Exception e, String metodo) {
		StringWriter sw = new StringWriter();
		e.printStackTrace(new PrintWriter(sw));
		System.out.println("Erro! inventarioDiarioCopiaJob." + metodo + ": " + e.getMessage() + " - " + sw.toString());
	}
}
