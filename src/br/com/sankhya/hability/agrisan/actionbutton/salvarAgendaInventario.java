package br.com.sankhya.hability.agrisan.actionbutton;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.TreeMap;

import br.com.sankhya.extensions.actionbutton.AcaoRotinaJava;
import br.com.sankhya.extensions.actionbutton.ContextoAcao;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;

/**
 * INVENTARIO DIARIO AGRISAN - GRAVA A AGENDA (DIAS DE TRABALHO E FERIADOS) DO DASHBOARD NAS PREFERENCIAS.
 *
 * PARAMETROS: REGIME (TEXTO: SEG-SEX OU SEG-SAB), FERIADOS (TEXTO: dd/MM/yyyy SEPARADOS POR VIRGULA).
 * GRAVA AD_INVDIAREGIME E AD_INVDIAFERIAD   (TSIPAR.TEXTO, CODUSU = 0). AS PREFERENCIAS PRECISAM EXISTIR
 * (script preferencias_inventario_diario.sql). FERIADOS ANTERIORES AO ANO PASSADO SAO DESCARTADOS (O TEXTO TEM LIMITE).
 * BOTAO NA INSTANCIA ContagemEstoque, COMO OS DEMAIS DO DASHBOARD (ACHADO PELA CLASSE NA TSIBTA).
 */
public class salvarAgendaInventario implements AcaoRotinaJava {

	@Override
	public void doAction(ContextoAcao ctx) throws Exception {
		try {
			Object r = ctx.getParam("REGIME");
			String regime = r == null ? "" : r.toString().trim().toUpperCase();
			if (!inventarioDiarioUtil.SEG_SEX.equals(regime) && !inventarioDiarioUtil.SEG_SAB.equals(regime)) {
				throw new IllegalArgumentException("Regime inválido: \"" + regime + "\". Use SEG-SEX ou SEG-SAB.");
			}
			Object f = ctx.getParam("FERIADOS");
			ctx.setMensagemRetorno(salvar(regime, f == null ? "" : f.toString()));
		} catch (Exception e) {
			inventarioUtil.handleException(e, "salvarAgendaInventario");
		}
	}

	public static String salvar(String regime, String feriadosTxt) throws Exception {
		SimpleDateFormat sdf = new SimpleDateFormat("dd/MM/yyyy");
		sdf.setLenient(false);
		int anoMinimo = Calendar.getInstance().get(Calendar.YEAR) - 1;
		TreeMap<Date, String> feriados = new TreeMap<Date, String>(); // ORDENADO E SEM REPETIDOS
		for (String s : inventarioDiarioUtil.lista(feriadosTxt, "[,;\\s]+")) {
			Date d;
			try {
				d = sdf.parse(s);
			} catch (Exception e) {
				throw new IllegalArgumentException("Feriado inválido: \"" + s + "\" (use dd/mm/aaaa).");
			}
			Calendar c = Calendar.getInstance();
			c.setTime(d);
			if (c.get(Calendar.YEAR) >= anoMinimo) feriados.put(d, sdf.format(d));
		}
		String texto = String.join(",", feriados.values());
		if (texto.length() > 3900) {
			throw new IllegalArgumentException("Feriados demais para a preferência (" + feriados.size() + " datas).");
		}

		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();
			grava(jdbc, inventarioDiarioUtil.PREF_REGIME, regime);
			grava(jdbc, inventarioDiarioUtil.PREF_FERIADOS, texto);
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
		return "Agenda do inventário diário gravada: " + (inventarioDiarioUtil.SEG_SAB.equals(regime) ? "segunda a sábado" : "segunda a sexta")
				+ ", " + feriados.size() + " feriado(s).";
	}

	private static void grava(JdbcWrapper jdbc, String chave, String valor) throws Exception {
		if (inventarioUtil.contar(jdbc, "SELECT COUNT(1) FROM TSIPAR WHERE CHAVE = :CHAVE AND CODUSU = 0", "CHAVE", chave) == 0) {
			throw new IllegalStateException("A preferência " + chave + " não existe. Rode o script preferencias_inventario_diario.sql.");
		}
		if (valor.isEmpty()) {
			inventarioUtil.executar(jdbc, "UPDATE TSIPAR SET TEXTO = NULL WHERE CHAVE = :CHAVE AND CODUSU = 0", "CHAVE", chave);
		} else {
			inventarioUtil.executar(jdbc, "UPDATE TSIPAR SET TEXTO = :TEXTO WHERE CHAVE = :CHAVE AND CODUSU = 0",
					"TEXTO", valor, "CHAVE", chave);
		}
	}
}
