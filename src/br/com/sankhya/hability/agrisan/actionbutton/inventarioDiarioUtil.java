package br.com.sankhya.hability.agrisan.actionbutton;

import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.sql.NativeSql;
import br.com.sankhya.jape.vo.DynamicVO;
import br.com.sankhya.jape.wrapper.JapeFactory;

/**
 * INVENTARIO DIARIO AGRISAN - PREFERENCIAS, AGENDA (DIAS DE TRABALHO E FERIADOS) E REGRA DAS DATAS DA COPIA.
 *
 * USADO PELOS JOBS (inventarioDiarioCopiaJob / inventarioDiarioEmailJob), PELA TRAVA (iteEPJ) E PELO BOTAO
 * salvarAgendaInventario. O DASHBOARD "INVENTARIO DIARIO" REPETE A MESMA REGRA EM JAVASCRIPT (dataCopiaDoDia).
 *
 * PREFERENCIAS (TSIPAR, CODUSU = 0):
 *  AD_INVDIAEMP      TEXTO   EMPRESAS QUE PARTICIPAM (COPIA, E-MAIL E TRAVA). EX.: 1,10,15
 *  AD_INVDIAEMAIL    TEXTO   E-MAILS QUE RECEBEM OS EXCEL DAS COPIAS. EX.: a@agrisan.com.br;b@agrisan.com.br
 *  AD_INVDIAUSU      TEXTO   CODIGOS DOS USUARIOS QUE RECEBEM O ALERTA (TSIAVI). EX.: 184,12
 *  AD_INVDIAMODEM    INTEIRO MODELO DE E-MAIL (ASSUNTO, CORPO E CONTA SMTP)
 *  AD_INVDIAREGIME   TEXTO   SEG-SEX OU SEG-SAB (VAZIO = SEG-SEX)
 *  AD_INVDIAFERIAD   TEXTO   FERIADOS dd/MM/yyyy SEPARADOS POR VIRGULA (GRAVADO PELA AGENDA DO DASHBOARD)
 *
 * REGRA (DIA H = HOJE):
 *  - H NAO E DIA DE TRABALHO (FIM DE SEMANA PELO REGIME OU FERIADO): NAO HA COPIA, CONTAGEM NEM TRAVA;
 *  - COPIA COM A DATA DO ULTIMO DIA DE TRABALHO ANTES DE H (P), CONTAGEM COM A DATA DE H. TERCA A SEXTA: COPIA DE
 *    ONTEM; SEGUNDA: COPIA DE SEXTA (SABADO NO SEG-SAB); DIA SEGUINTE A FERIADO: COPIA DO DIA ANTERIOR AO FERIADO.
 *  - PRODUTOS DA COPIA = OS QUE MOVIMENTARAM ESTOQUE DE P ATE ONTEM (INCLUI OS DIAS SEM TRABALHO NO MEIO, EX.: NA
 *    SEGUNDA, SEXTA + SABADO + DOMINGO).
 *  OBS.: A IDEIA INICIAL ERA "SEGUNDA = COPIA E CONTAGEM NO MESMO DIA", MAS ENTAO A COPIA DE SEGUNDA (MOVIMENTO DE
 *  SEXTA) E A DE TERCA (MOVIMENTO DE SEGUNDA) TERIAM A MESMA DATA E SE MISTURARIAM NA TGFCTE. DATAR PELO ULTIMO DIA DE
 *  TRABALHO MANTEM UMA COPIA POR DATA.
 */
public class inventarioDiarioUtil {

	public static final String PREF_EMPRESAS = "AD_INVDIAEMP";
	public static final String PREF_EMAILS = "AD_INVDIAEMAIL";
	public static final String PREF_USUARIOS = "AD_INVDIAUSU";
	public static final String PREF_MODELO_EMAIL = "AD_INVDIAMODEM";
	public static final String PREF_REGIME = "AD_INVDIAREGIME";
	public static final String PREF_FERIADOS = "AD_INVDIAFERIAD";

	public static final String SEG_SEX = "SEG-SEX";
	public static final String SEG_SAB = "SEG-SAB";

	/**
	 * ITENS DE NOTA QUE MOVIMENTARAM ESTOQUE NA EMPRESA NO PERIODO [:INI, :FIM) (MESMO CRITERIO DA TRAVA ANTIGA:
	 * TGFITE.ATUALESTOQUE <> 0 PELA TGFCAB.DTNEG). USADO EM "EXISTS" / "IN" PELOS JOBS. ALIAS: ITM / CBM.
	 */
	public static final String SQL_MOVIMENTO = "SELECT ITM.CODPROD FROM TGFITE ITM INNER JOIN TGFCAB CBM ON CBM.NUNOTA = ITM.NUNOTA"
			+ " WHERE ITM.CODEMP = :CODEMP AND ITM.ATUALESTOQUE <> 0 AND CBM.DTNEG >= :INI AND CBM.DTNEG < :FIM";

	/** LIMITE DE DIAS PARA TRAS NA BUSCA DO ULTIMO DIA DE TRABALHO (EVITA LACO INFINITO COM AGENDA ERRADA). */
	private static final int MAX_DIAS_ATRAS = 31;

	/** DATAS DO INVENTARIO DE UM DIA. */
	public static class DiaInventario {
		/** DIA DA CONTAGEM (HOJE). */
		public final Timestamp dtContagem;
		/** DATA DA COPIA (ONTEM OU HOJE). */
		public final Timestamp dtCopia;
		/** INICIO DO PERIODO DE MOVIMENTO (INCLUSIVO); FIM = dtContagem (EXCLUSIVO). */
		public final Timestamp inicioMovimento;

		DiaInventario(Timestamp dtContagem, Timestamp dtCopia, Timestamp inicioMovimento) {
			this.dtContagem = dtContagem;
			this.dtCopia = dtCopia;
			this.inicioMovimento = inicioMovimento;
		}

		public boolean mesmoDia() {
			return dtCopia.equals(dtContagem);
		}

		@Override
		public String toString() {
			return "cópia " + fmt(dtCopia) + " / contagem " + fmt(dtContagem) + " / movimento de " + fmt(inicioMovimento)
					+ " até " + fmt(new Timestamp(dtContagem.getTime() - 1));
		}
	}

	/** AGENDA: REGIME (SEG-SEX / SEG-SAB) E FERIADOS. */
	public static class Agenda {
		public final String regime;
		public final Set<String> feriados; // dd/MM/yyyy

		public Agenda(String regime, Set<String> feriados) {
			this.regime = SEG_SAB.equalsIgnoreCase(trim(regime)) ? SEG_SAB : SEG_SEX;
			this.feriados = feriados;
		}

		public boolean diaDeTrabalho(Calendar dia) {
			int dow = dia.get(Calendar.DAY_OF_WEEK);
			if (dow == Calendar.SUNDAY) return false;
			if (dow == Calendar.SATURDAY && !SEG_SAB.equals(regime)) return false;
			return !feriados.contains(fmt(new Timestamp(dia.getTimeInMillis())));
		}

		/** DATAS DO INVENTARIO DO DIA; NULL QUANDO O DIA NAO E DE TRABALHO (NAO HA INVENTARIO DIARIO). */
		public DiaInventario diaInventario(Timestamp dia) {
			Calendar h = inicioDoDia(dia);
			if (!diaDeTrabalho(h)) return null;
			// ULTIMO DIA DE TRABALHO ANTES DE HOJE: O MOVIMENTO DELE (E DOS DIAS SEM TRABALHO SEGUINTES) ENTRA NA COPIA,
			// QUE LEVA A DATA DELE. CADA DIA DE TRABALHO E A DATA DE UMA SO COPIA (NAO HA DUAS COPIAS NA MESMA DATA).
			Calendar p = (Calendar) h.clone();
			p.add(Calendar.DAY_OF_MONTH, -1);
			for (int i = 0; i < MAX_DIAS_ATRAS && !diaDeTrabalho(p); i++) {
				p.add(Calendar.DAY_OF_MONTH, -1);
			}
			return new DiaInventario(ts(h), ts(p), ts(p));
		}
	}

	/** LE A AGENDA DAS PREFERENCIAS. */
	public static Agenda agenda() throws Exception {
		Set<String> feriados = new HashSet<String>();
		for (String f : lista(texto(PREF_FERIADOS), "[,;\\s]+")) {
			feriados.add(f);
		}
		return new Agenda(texto(PREF_REGIME), feriados);
	}

	/** EMPRESAS DA PREFERENCIA AD_INVDIAEMP (VAZIA = NENHUMA EMPRESA PARTICIPA). */
	public static List<BigDecimal> empresas() throws Exception {
		return numeros(texto(PREF_EMPRESAS));
	}

	public static List<BigDecimal> usuarios() throws Exception {
		return numeros(texto(PREF_USUARIOS));
	}

	public static List<String> emails() throws Exception {
		List<String> r = new ArrayList<String>();
		for (String e : lista(texto(PREF_EMAILS), "[,;\\s]+")) {
			if (e.contains("@")) r.add(e);
		}
		return r;
	}

	public static BigDecimal modeloEmail() throws Exception {
		DynamicVO p = parametro(PREF_MODELO_EMAIL);
		return p == null ? null : p.asBigDecimal("INTEIRO");
	}

	/** TEXTO DA PREFERENCIA (NULL SE NAO EXISTIR). */
	public static String texto(String chave) throws Exception {
		DynamicVO p = parametro(chave);
		if (p == null) return null;
		Object t = p.getProperty("TEXTO");
		if (t == null) return null;
		if (t instanceof char[]) return new String((char[]) t);
		return t.toString();
	}

	public static DynamicVO parametro(String chave) throws Exception {
		return JapeFactory.dao("ParametroSistema").findOne("CHAVE = ? AND CODUSU = 0", chave);
	}

	public static List<BigDecimal> numeros(String txt) {
		List<BigDecimal> r = new ArrayList<BigDecimal>();
		for (String s : lista(txt, "[,;\\s]+")) {
			try {
				r.add(new BigDecimal(s));
			} catch (NumberFormatException e) {
				System.out.println("Inventario diario: valor ignorado na preferencia: " + s);
			}
		}
		return r;
	}

	public static List<String> lista(String txt, String separador) {
		List<String> r = new ArrayList<String>();
		if (txt == null) return r;
		for (String s : txt.split(separador)) {
			if (!s.trim().isEmpty()) r.add(s.trim());
		}
		return r;
	}

	/** "1,10,15" PARA USAR EM "IN (...)" (SO NUMEROS, SEM RISCO DE SQL INJETADO). */
	public static String inList(List<BigDecimal> nums) {
		StringBuilder sb = new StringBuilder();
		for (BigDecimal n : nums) {
			if (sb.length() > 0) sb.append(',');
			sb.append(n.toPlainString());
		}
		return sb.length() == 0 ? "NULL" : sb.toString();
	}

	/** CONSULTA -> LISTA DE LINHAS {COLUNA: VALOR} (PARAMETROS NOMEADOS: "NOME", valor, "NOME2", valor2...). */
	public static List<Map<String, Object>> linhas(JdbcWrapper jdbc, String sql, Object... paramsNomeValor) throws Exception {
		List<Map<String, Object>> r = new ArrayList<Map<String, Object>>();
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			for (int i = 0; i < paramsNomeValor.length; i += 2) {
				query.setNamedParameter((String) paramsNomeValor[i], paramsNomeValor[i + 1]);
			}
			query.appendSql(sql);
			rset = query.executeQuery();
			ResultSetMetaData md = rset.getMetaData();
			while (rset.next()) {
				Map<String, Object> l = new LinkedHashMap<String, Object>();
				for (int c = 1; c <= md.getColumnCount(); c++) {
					l.put(md.getColumnLabel(c).toUpperCase(), rset.getObject(c));
				}
				r.add(l);
			}
		} finally {
			inventarioUtil.fechar(rset);
			NativeSql.releaseResources(query);
		}
		return r;
	}

	public static BigDecimal bd(Object v) {
		if (v == null) return BigDecimal.ZERO;
		if (v instanceof BigDecimal) return (BigDecimal) v;
		return new BigDecimal(v.toString());
	}

	public static String str(Object v) {
		return v == null ? "" : v.toString().trim();
	}

	public static Calendar inicioDoDia(Timestamp t) {
		Calendar c = Calendar.getInstance();
		c.setTimeInMillis(t.getTime());
		c.set(Calendar.HOUR_OF_DAY, 0);
		c.set(Calendar.MINUTE, 0);
		c.set(Calendar.SECOND, 0);
		c.set(Calendar.MILLISECOND, 0);
		return c;
	}

	public static Timestamp hoje() {
		return ts(inicioDoDia(new Timestamp(System.currentTimeMillis())));
	}

	public static Timestamp ts(Calendar c) {
		return new Timestamp(c.getTimeInMillis());
	}

	public static String fmt(Timestamp t) {
		return new SimpleDateFormat("dd/MM/yyyy").format(t);
	}

	private static String trim(String s) {
		return s == null ? "" : s.trim();
	}
}
