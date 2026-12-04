package br.com.sankhya.hability.agrisan.actionbutton;

import java.io.PrintWriter;
import java.io.StringWriter;
import java.math.BigDecimal;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.List;

import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.sql.NativeSql;
import br.com.sankhya.modelcore.MGEModelException;

/**
 * INVENTARIO AGRISAN - ROTINAS COMUNS DAS ACOES gerarContagemFinal, removerItensInventario E incluirItemInventario.
 *
 * TGFCTE: COPIA = SEQUENCIA 1 NA DATA DA COPIA; CONTAGEM N = SEQUENCIA N + 1 NA DATA DA CONTAGEM.
 * "ITEM" DO INVENTARIO = CODEMP / CODLOCAL / CODPROD / CODPARC / CONTROLE (MESMA CHAVE DO AJUSTE NATIVO,
 * SEM CODVOL / TIPO).
 */
public class inventarioUtil {

	/** ITEM DO INVENTARIO (CHAVE DO AJUSTE NATIVO, SEM CODEMP). */
	public static class ItemInventario {
		public final BigDecimal codLocal;
		public final BigDecimal codProd;
		public final BigDecimal codParc;
		public final String controle;
		/** 5o CAMPO OPCIONAL (QUANTIDADE, USADO PELO gravarContagemItens); NULL QUANDO NAO INFORMADO. */
		public final String quantidade;

		public ItemInventario(BigDecimal codLocal, BigDecimal codProd, BigDecimal codParc, String controle) {
			this(codLocal, codProd, codParc, controle, null);
		}

		public ItemInventario(BigDecimal codLocal, BigDecimal codProd, BigDecimal codParc, String controle, String quantidade) {
			this.codLocal = codLocal;
			this.codProd = codProd;
			this.codParc = codParc;
			this.controle = controleTGFCTE(controle);
			this.quantidade = quantidade == null || quantidade.trim().isEmpty() ? null : quantidade.trim();
		}

		@Override
		public String toString() {
			return "produto " + codProd + " / local " + codLocal
					+ (" ".equals(controle) ? "" : " / controle " + controle)
					+ (codParc.signum() == 0 ? "" : " / parceiro " + codParc);
		}
	}

	/**
	 * LE A LISTA DE ITENS ENVIADA PELA TELA: ITENS SEPARADOS POR ";" E CAMPOS POR "|", NA ORDEM
	 * CODLOCAL|CODPROD|CONTROLE|CODPARC (CONTROLE E CODPARC OPCIONAIS). EX.: "0|9||0;0|2477|LOTE1|0"
	 * O gravarContagemItens USA UM 5o CAMPO COM A QUANTIDADE: CODLOCAL|CODPROD|CONTROLE|CODPARC|QTD.
	 */
	public static List<ItemInventario> lerItens(Object valor) {
		List<ItemInventario> itens = new ArrayList<ItemInventario>();
		if (valor == null) {
			return itens;
		}
		for (String linha : valor.toString().split(";")) {
			if (linha.trim().isEmpty()) {
				continue;
			}
			String[] c = linha.split("\\|", -1);
			if (c.length < 2) {
				throw new IllegalArgumentException("Item inválido: \"" + linha + "\". Use CODLOCAL|CODPROD|CONTROLE|CODPARC.");
			}
			BigDecimal codLocal = toBigDecimal(c[0], "Local do item " + linha);
			BigDecimal codProd = toBigDecimal(c[1], "Produto do item " + linha);
			String controle = c.length > 2 ? c[2] : null;
			BigDecimal codParc = c.length > 3 && !c[3].trim().isEmpty() ? toBigDecimal(c[3], "Parceiro do item " + linha) : BigDecimal.ZERO;
			String quantidade = c.length > 4 ? c[4] : null;
			itens.add(new ItemInventario(codLocal, codProd, codParc, controle, quantidade));
		}
		return itens;
	}

	/** TGFCTE GRAVA " " QUANDO NAO HA CONTROLE (NO ORACLE "" VIRA NULL E NAO BATE NO "="). */
	public static String controleTGFCTE(String controle) {
		return controle == null || controle.trim().isEmpty() ? " " : controle;
	}

	public static int contar(JdbcWrapper jdbc, String sql, Object... paramsNomeValor) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		ResultSet rset = null;
		try {
			for (int i = 0; i < paramsNomeValor.length; i += 2) {
				query.setNamedParameter((String) paramsNomeValor[i], paramsNomeValor[i + 1]);
			}
			query.appendSql(sql);
			rset = query.executeQuery();
			return rset.next() ? rset.getInt(1) : 0;
		} finally {
			fechar(rset);
			NativeSql.releaseResources(query);
		}
	}

	public static void executar(JdbcWrapper jdbc, String sql, Object... paramsNomeValor) throws Exception {
		NativeSql query = new NativeSql(jdbc);
		try {
			for (int i = 0; i < paramsNomeValor.length; i += 2) {
				query.setNamedParameter((String) paramsNomeValor[i], paramsNomeValor[i + 1]);
			}
			query.appendSql(sql);
			query.executeUpdate();
		} finally {
			NativeSql.releaseResources(query);
		}
	}

	/** AD_CONTFINAL = 'S': CONTAGEM FINAL (GERADA OU MARCADA PELO gerarContagemFinal; O desfazerContagemFinal EXCLUI). */
	public static final String FINAL = "S";
	/** AD_CONTFINAL = 'M': SO EM DADOS DA VERSAO 2026-11-25 (MARCA ANTIGA); O desfazerContagemFinal SO DESMARCA. */
	public static final String FINAL_LEGADO = "M";

	/**
	 * SEQUENCIA DA CONTAGEM FINAL (LINHAS COM AD_CONTFINAL = 'S' OU 'M', GRAVADAS PELO gerarContagemFinal) NA DATA DA
	 * CONTAGEM; 0 SE AINDA NAO FOI GERADA. A ULTIMA CONTAGEM E SEMPRE A FINAL: DEPOIS DELA O INVENTARIO NAO RECEBE NOVAS
	 * QUANTIDADES (ATE O desfazerContagemFinal).
	 */
	public static int sequenciaFinal(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem) throws Exception {
		return contar(jdbc, "SELECT NVL(MAX(SEQUENCIA), 0) FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCONTAGEM "
				+ "AND SEQUENCIA > 1 AND AD_CONTFINAL IN ('S', 'M')", "CODEMP", codEmp, "DTCONTAGEM", dtContagem);
	}

	/** RECUSA A GRAVACAO QUANDO O INVENTARIO JA TEM CONTAGEM FINAL. */
	public static void exigeSemContagemFinal(JdbcWrapper jdbc, BigDecimal codEmp, Timestamp dtContagem) throws Exception {
		int seqFinal = sequenciaFinal(jdbc, codEmp, dtContagem);
		if (seqFinal > 0) {
			throw new IllegalStateException("O inventário de " + fmt(dtContagem) + " já tem a contagem final (" + (seqFinal - 1)
					+ "ª contagem). Não é possível gravar quantidades depois dela.");
		}
	}

	public static void fechar(ResultSet rset) {
		if (rset != null) {
			try { rset.close(); } catch (Exception e) { /* IGNORA */ }
		}
	}

	public static boolean vazio(Object valor) {
		return valor == null || valor.toString().trim().isEmpty();
	}

	public static BigDecimal toBigDecimal(Object valor, String campo) {
		if (vazio(valor)) {
			throw new IllegalArgumentException("Informe o parâmetro: " + campo + ".");
		}
		if (valor instanceof BigDecimal) {
			return (BigDecimal) valor;
		}
		return new BigDecimal(valor.toString().trim().replace(",", "."));
	}

	/** ACEITA java.util.Date / Timestamp (PARAMETRO DATA DO BOTAO) OU TEXTO dd/MM/yyyy (CHAMADA PELO DASHBOARD). */
	public static Timestamp toTimestamp(Object valor, String campo) throws Exception {
		if (vazio(valor)) {
			throw new IllegalArgumentException("Informe o parâmetro: " + campo + ".");
		}
		java.util.Date data;
		if (valor instanceof java.util.Date) {
			data = (java.util.Date) valor;
		} else {
			String txt = valor.toString().trim();
			if (txt.length() > 10) {
				txt = txt.substring(0, 10);
			}
			SimpleDateFormat sdf = new SimpleDateFormat("dd/MM/yyyy");
			sdf.setLenient(false);
			data = sdf.parse(txt);
		}
		// TGFCTE.DTCONTAGEM E GRAVADA SEM HORA: ZERA A HORA PARA BATER NO "=" DAS CONSULTAS
		java.util.Calendar cal = java.util.Calendar.getInstance();
		cal.setTime(data);
		cal.set(java.util.Calendar.HOUR_OF_DAY, 0);
		cal.set(java.util.Calendar.MINUTE, 0);
		cal.set(java.util.Calendar.SECOND, 0);
		cal.set(java.util.Calendar.MILLISECOND, 0);
		return new Timestamp(cal.getTimeInMillis());
	}

	public static String fmt(Timestamp data) {
		return new SimpleDateFormat("dd/MM/yyyy").format(data);
	}

	/** LANCA O ERRO PARA O SANKHYA DESFAZER A TRANSACAO (NADA FICA GRAVADO PELA METADE). */
	public static void handleException(Exception e, String metodo) throws MGEModelException {
		StringWriter sw = new StringWriter();
		e.printStackTrace(new PrintWriter(sw));
		System.out.println("Erro! " + metodo + ": " + e.getMessage() + " - " + sw.toString());
		MGEModelException.throwMe(new IllegalStateException(e.getMessage(), e));
	}

}
