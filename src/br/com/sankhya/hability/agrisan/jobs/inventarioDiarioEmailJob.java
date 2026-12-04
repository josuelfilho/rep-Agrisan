package br.com.sankhya.hability.agrisan.jobs;

import java.io.PrintWriter;
import java.io.StringWriter;
import java.math.BigDecimal;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.cuckoo.core.ScheduledAction;
import org.cuckoo.core.ScheduledActionContext;

import com.sankhya.util.TimeUtils;

import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil.Agenda;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil.DiaInventario;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioUtil;
import br.com.sankhya.jape.EntityFacade;
import br.com.sankhya.jape.core.JapeSession;
import br.com.sankhya.jape.dao.JdbcWrapper;
import br.com.sankhya.jape.vo.DynamicVO;
import br.com.sankhya.jape.wrapper.JapeFactory;
import br.com.sankhya.modelcore.auth.AuthenticationInfo;
import br.com.sankhya.modelcore.util.DynamicEntityNames;
import br.com.sankhya.modelcore.util.EntityFacadeFactory;
import br.com.sankhya.modelcore.util.SPBeanUtils;
import br.com.sankhya.ws.ServiceContext;

/*JOB: INVENTARIO DIARIO - DEPOIS DA COPIA (AGENDAR APOS O inventarioDiarioCopiaJob, EX.: 05:20):
  1. E-MAIL PARA CADA ENDERECO DA PREFERENCIA AD_INVDIAEMAIL COM UM EXCEL POR EMPRESA (LISTAGEM PARA IMPRIMIR E CONTAR).
     MESMO PADRAO DO enviaBoletosByEmail (KTELI): FILA DE MENSAGENS (MSDFilaMensagem), ANEXO (AnexoMensagem) E LIGACAO
     (AnexoPorMensagem). ASSUNTO, CORPO E CONTA SMTP DO MODELO DE E-MAIL DA PREFERENCIA AD_INVDIAMODEM. VARIAVEIS DO MODELO:
       &{DATA_CONTAGEM} &{DATA_COPIA} &{PERIODO_MOVIMENTO} &{RESUMO_EMPRESAS} (TABELA HTML) &{DATAEMISSAO}
     SEM MODELO: ASSUNTO E CORPO PADRAO E CONTA SMTP PADRAO DO SISTEMA.
  2. ALERTA (TSIAVI, ENTIDADE AvisoSistema) PARA OS USUARIOS DA PREFERENCIA AD_INVDIAUSU: COPIA FEITA OU NAO, ITENS A
     CONTAR, PARA QUEM FOI O E-MAIL E O QUE FAZER.
  - A LISTAGEM NAO MOSTRA A QUANTIDADE DA COPIA (CONTAGEM AS CEGAS): TEM AS COLUNAS "QTD. CONTADA" E "OBSERVACAO" EM BRANCO.
  - NAO REPETE NO MESMO DIA: E-MAIL COM O MESMO ASSUNTO PARA O MESMO ENDERECO E ALERTA COM O MESMO TITULO PARA O MESMO
    USUARIO JA CRIADOS HOJE SAO PULADOS (PODE RODAR DE NOVO SE A COPIA ATRASAR).
  - DIA SEM TRABALHO: NAO FAZ NADA.*/
public class inventarioDiarioEmailJob implements ScheduledAction {

	/** IMPORTANCIA DO ALERTA NA TSIAVI. O EXEMPLO DO "URGENTE" (JANELA NO CENTRO DA TELA) VEIO COM 0. */
	private static final BigDecimal IMPORTANCIA_ALERTA = BigDecimal.ZERO;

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

	/** SITUACAO DE UMA EMPRESA NO DIA. */
	static class Situacao {
		BigDecimal codEmp;
		String nome;
		int linhas, produtos, locais, contados, movimentados;
		byte[] excel;
		String arquivo;

		boolean temCopia() { return linhas > 0; }

		String texto() {
			if (temCopia()) {
				return "Emp " + codEmp + " - " + nome + ": " + produtos + " produto(s) em " + linhas + " item(ns) / " + locais
						+ " local(is) para contar" + (contados > 0 ? " (" + contados + " já contado(s))" : "");
			}
			if (movimentados == 0) return "Emp " + codEmp + " - " + nome + ": sem movimentação, nada a contar";
			return "Emp " + codEmp + " - " + nome + ": CÓPIA NÃO GERADA (" + movimentados + " produto(s) movimentados) - verifique o job da cópia";
		}
	}

	public static String executar(Timestamp dia) throws Exception {
		Agenda agenda = inventarioDiarioUtil.agenda();
		DiaInventario inv = agenda.diaInventario(dia);
		if (inv == null) {
			return "Inventário diário: " + inventarioDiarioUtil.fmt(dia) + " não é dia de trabalho. Nada enviado.";
		}
		List<BigDecimal> empresas = inventarioDiarioUtil.empresas();
		if (empresas.isEmpty()) {
			return "Inventário diário: preferência " + inventarioDiarioUtil.PREF_EMPRESAS + " sem empresas. Nada enviado.";
		}

		List<Situacao> sits = situacoes(empresas, inv);
		StringBuilder log = new StringBuilder("Inventário diário: " + inv + ".");

		// 1. E-MAIL COM OS EXCEL
		List<String> emails = inventarioDiarioUtil.emails();
		int enviados = 0;
		String assunto = null;
		if (emails.isEmpty()) {
			log.append(" | E-mail: preferência ").append(inventarioDiarioUtil.PREF_EMAILS).append(" vazia.");
		} else {
			BigDecimal codModelo = inventarioDiarioUtil.modeloEmail();
			DynamicVO modelo = codModelo == null ? null : JapeFactory.dao(DynamicEntityNames.MODELO_EMAIL).findByPK(codModelo);
			BigDecimal codSmtp = modelo == null ? null : modelo.asBigDecimal("CODSMTP");
			assunto = variaveis(modelo == null || modelo.asString("ASSUNTO") == null
					? "Inventário diário - contagem de &{DATA_CONTAGEM} (cópia de &{DATA_COPIA})" : modelo.asString("ASSUNTO"), inv, sits);
			String corpo = variaveis(modelo == null ? corpoPadrao() : String.valueOf(modelo.asClob("CONTEUDO")), inv, sits);

			List<BigDecimal> anexos = new ArrayList<BigDecimal>();
			for (Situacao s : sits) {
				if (s.excel != null) anexos.add(anexoEmail(s.excel, s.arquivo));
			}
			for (String email : emails) {
				if (jaEnviado(email, assunto)) continue;
				BigDecimal codFila = enviaEmail(assunto, corpo, email, codSmtp);
				for (BigDecimal nuAnexo : anexos) anexoVincEmail(codFila, nuAnexo);
				enviados++;
			}
			log.append(" | E-mail \"").append(assunto).append("\": ").append(enviados).append(" de ").append(emails.size())
					.append(" enviado(s) agora, ").append(anexos.size()).append(" anexo(s)").append(codModelo == null ? " (sem modelo: padrão)" : "");
		}

		// 2. ALERTA NA TELA (TSIAVI)
		String titulo = "Inventário diário " + new SimpleDateFormat("dd/MM").format(inv.dtContagem) + ": contagem a realizar";
		StringBuilder desc = new StringBuilder("Cópia de " + inventarioDiarioUtil.fmt(inv.dtCopia) + ", contagem em "
				+ inventarioDiarioUtil.fmt(inv.dtContagem) + " (movimento de " + inventarioDiarioUtil.fmt(inv.inicioMovimento) + " até ontem).\n");
		for (Situacao s : sits) desc.append(s.texto()).append("\n");
		desc.append(emails.isEmpty() ? "Listagem não enviada por e-mail (sem destinatários)." : "Listagem em Excel enviada para: " + String.join(", ", emails) + ".");
		String dica = "Abra o dashboard Inventário Diário: ele abre na contagem do dia. Os produtos da cópia só movimentam "
				+ "depois de contados (trava de movimentação sem inventário).";
		int avisos = 0;
		for (BigDecimal codUsu : inventarioDiarioUtil.usuarios()) {
			if (alerta(codUsu, titulo, desc.toString(), dica)) avisos++;
		}
		log.append(" | Alertas: ").append(avisos).append(".");
		for (Situacao s : sits) log.append(" | ").append(s.texto());
		return log.toString();
	}

	private static List<Situacao> situacoes(List<BigDecimal> empresas, DiaInventario inv) throws Exception {
		List<Situacao> sits = new ArrayList<Situacao>();
		JapeSession.SessionHandle hnd = null;
		JdbcWrapper jdbc = null;
		try {
			hnd = JapeSession.open();
			hnd.setCanTimeout(false);
			hnd.setFindersMaxRows(-1);
			EntityFacade entity = EntityFacadeFactory.getDWFFacade();
			jdbc = entity.getJdbcWrapper();
			jdbc.openSession();
			for (BigDecimal codEmp : empresas) {
				Situacao s = new Situacao();
				s.codEmp = codEmp;
				List<Map<String, Object>> emp = inventarioDiarioUtil.linhas(jdbc,
						"SELECT NOMEFANTASIA FROM TSIEMP WHERE CODEMP = :CODEMP", "CODEMP", codEmp);
				s.nome = emp.isEmpty() ? "?" : inventarioDiarioUtil.str(emp.get(0).get("NOMEFANTASIA"));

				Map<String, Object> tot = inventarioDiarioUtil.linhas(jdbc,
						"SELECT COUNT(1) AS LINHAS, COUNT(DISTINCT CODPROD) AS PRODUTOS, COUNT(DISTINCT CODLOCAL) AS LOCAIS,"
						+ " (SELECT COUNT(DISTINCT C.CODPROD) FROM TGFCTE C WHERE C.CODEMP = :CODEMP AND C.DTCONTAGEM = :DTCONT AND C.SEQUENCIA > 1) AS CONTADOS"
						+ " FROM TGFCTE WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1",
						"CODEMP", codEmp, "DTCOPIA", inv.dtCopia, "DTCONT", inv.dtContagem).get(0);
				s.linhas = inventarioDiarioUtil.bd(tot.get("LINHAS")).intValue();
				s.produtos = inventarioDiarioUtil.bd(tot.get("PRODUTOS")).intValue();
				s.locais = inventarioDiarioUtil.bd(tot.get("LOCAIS")).intValue();
				s.contados = inventarioDiarioUtil.bd(tot.get("CONTADOS")).intValue();
				if (!s.temCopia()) {
					s.movimentados = inventarioUtil.contar(jdbc, "SELECT COUNT(DISTINCT CODPROD) FROM (" + inventarioDiarioUtil.SQL_MOVIMENTO + ")",
							"CODEMP", codEmp, "INI", inv.inicioMovimento, "FIM", inv.dtContagem);
				} else {
					s.excel = listagem(jdbc, s, inv);
					s.arquivo = "InventarioDiario_Emp" + codEmp + "_Contagem" + new SimpleDateFormat("ddMMyyyy").format(inv.dtContagem) + ".xlsx";
				}
				sits.add(s);
			}
		} finally {
			JdbcWrapper.closeSession(jdbc);
			JapeSession.close(hnd);
		}
		return sits;
	}

	/** EXCEL DA EMPRESA: UMA LINHA POR ITEM DA COPIA (LOCAL / PRODUTO / CONTROLE / PARCEIRO), ORDENADO POR LOCAL E DESCRICAO. */
	private static byte[] listagem(JdbcWrapper jdbc, Situacao s, DiaInventario inv) throws Exception {
		List<Map<String, Object>> rows = inventarioDiarioUtil.linhas(jdbc,
				"SELECT CTE.CODLOCAL, LOC.DESCRLOCAL, CTE.CODPROD, PRO.DESCRPROD, PRO.REFERENCIA, GRU.DESCRGRUPOPROD,"
				+ "       CTE.CODVOL, CTE.CONTROLE, CTE.CODPARC, PAR.NOMEPARC\n"
				+ "  FROM (SELECT DISTINCT CODLOCAL, CODPROD, CONTROLE, CODPARC, CODVOL FROM TGFCTE"
				+ "         WHERE CODEMP = :CODEMP AND DTCONTAGEM = :DTCOPIA AND SEQUENCIA = 1) CTE\n"
				+ " INNER JOIN TGFPRO PRO ON PRO.CODPROD = CTE.CODPROD\n"
				+ "  LEFT JOIN TGFGRU GRU ON GRU.CODGRUPOPROD = PRO.CODGRUPOPROD\n"
				+ "  LEFT JOIN TGFLOC LOC ON LOC.CODLOCAL = CTE.CODLOCAL\n"
				+ "  LEFT JOIN TGFPAR PAR ON PAR.CODPARC = CTE.CODPARC AND CTE.CODPARC <> 0\n"
				+ " ORDER BY CTE.CODLOCAL, PRO.DESCRPROD, CTE.CODPROD, CTE.CONTROLE",
				"CODEMP", s.codEmp, "DTCOPIA", inv.dtCopia);
		List<Object[]> linhas = new ArrayList<Object[]>();
		int n = 0;
		for (Map<String, Object> r : rows) {
			BigDecimal codParc = inventarioDiarioUtil.bd(r.get("CODPARC"));
			linhas.add(new Object[] { ++n, inventarioDiarioUtil.bd(r.get("CODLOCAL")), inventarioDiarioUtil.str(r.get("DESCRLOCAL")),
					inventarioDiarioUtil.bd(r.get("CODPROD")), inventarioDiarioUtil.str(r.get("DESCRPROD")),
					inventarioDiarioUtil.str(r.get("REFERENCIA")), inventarioDiarioUtil.str(r.get("DESCRGRUPOPROD")),
					inventarioDiarioUtil.str(r.get("CODVOL")), inventarioDiarioUtil.str(r.get("CONTROLE")),
					codParc.signum() == 0 ? "" : codParc + " - " + inventarioDiarioUtil.str(r.get("NOMEPARC")), null, null });
		}
		String titulo = "Inventário diário - Emp " + s.codEmp + " " + s.nome + " - contagem " + inventarioDiarioUtil.fmt(inv.dtContagem)
				+ " (cópia " + inventarioDiarioUtil.fmt(inv.dtCopia) + ")";
		return xlsxSimples.gerar("Emp " + s.codEmp + " " + new SimpleDateFormat("dd-MM").format(inv.dtContagem), titulo,
				new String[] { "Nº", "Local", "Desc. local", "Produto", "Descrição", "Referência", "Grupo", "Un.", "Controle",
						"Parceiro", "Qtd. contada", "Observação" },
				new double[] { 5, 7, 20, 9, 44, 14, 18, 6, 14, 18, 14, 24 }, linhas);
	}

	private static String corpoPadrao() {
		return "<p>Bom dia,</p><p>Segue a listagem do <b>inventário diário</b> para a contagem de <b>&{DATA_CONTAGEM}</b> "
				+ "(cópia de estoque de &{DATA_COPIA}; produtos que movimentaram &{PERIODO_MOVIMENTO}).</p>"
				+ "&{RESUMO_EMPRESAS}"
				+ "<p>Imprima o Excel da sua empresa, conte e lance as quantidades no dashboard <b>Inventário Diário</b>. "
				+ "Os produtos da cópia só movimentam depois de contados.</p><p>E-mail automático gerado em &{DATAEMISSAO}.</p>";
	}

	private static String variaveis(String texto, DiaInventario inv, List<Situacao> sits) {
		StringBuilder resumo = new StringBuilder("<table border=\"1\" cellpadding=\"4\" cellspacing=\"0\" style=\"border-collapse:collapse;font-family:Arial;font-size:12px\">"
				+ "<tr style=\"background:#2e7d36;color:#fff\"><th>Empresa</th><th>Produtos</th><th>Itens</th><th>Locais</th><th>Situação</th></tr>");
		for (Situacao s : sits) {
			resumo.append("<tr><td>").append(s.codEmp).append(" - ").append(html(s.nome)).append("</td><td align=\"right\">")
					.append(s.produtos).append("</td><td align=\"right\">").append(s.linhas).append("</td><td align=\"right\">")
					.append(s.locais).append("</td><td>")
					.append(s.temCopia() ? "Excel anexo" : s.movimentados == 0 ? "Sem movimentação" : "<b style=\"color:#c62828\">Cópia não gerada</b>")
					.append("</td></tr>");
		}
		resumo.append("</table>");
		String periodo = "de " + inventarioDiarioUtil.fmt(inv.inicioMovimento) + " até "
				+ inventarioDiarioUtil.fmt(new Timestamp(inv.dtContagem.getTime() - 1));
		return texto.replace("&{DATA_CONTAGEM}", inventarioDiarioUtil.fmt(inv.dtContagem))
				.replace("&{DATA_COPIA}", inventarioDiarioUtil.fmt(inv.dtCopia))
				.replace("&{PERIODO_MOVIMENTO}", periodo)
				.replace("&{RESUMO_EMPRESAS}", resumo.toString())
				.replace("&{DATAEMISSAO}", new SimpleDateFormat("dd/MM/yyyy HH:mm").format(TimeUtils.getNow()));
	}

	private static String html(String s) {
		return s == null ? "" : s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;");
	}

	private static boolean jaEnviado(String email, String assunto) throws Exception {
		JapeSession.SessionHandle hnd = null;
		try {
			hnd = JapeSession.open();
			return JapeFactory.dao("MSDFilaMensagem").findOne("EMAIL = ? AND ASSUNTO = ? AND DTENTRADA >= ?",
					email, assunto, inventarioDiarioUtil.hoje()) != null;
		} finally {
			JapeSession.close(hnd);
		}
	}

	/** MESMO PADRAO DO enviaBoletosByEmail (KTELI). */
	private static BigDecimal enviaEmail(String titulo, String corpo, String email, BigDecimal codSmtp) throws Exception {
		JapeSession.SessionHandle hnd = null;
		try {
			hnd = JapeSession.open();
			DynamicVO envio = JapeFactory.dao("MSDFilaMensagem").create()
					.set("CODFILA", null)
					.set("CODMSG", null)
					.set("DTENTRADA", TimeUtils.getNow())
					.set("STATUS", "Pendente")
					.set("CODCON", BigDecimal.ZERO)
					.set("TENTENVIO", BigDecimal.ONE)
					.set("MENSAGEM", corpo.toCharArray())
					.set("TIPOENVIO", "E")
					.set("MAXTENTENVIO", BigDecimal.valueOf(3))
					.set("NUANEXO", null)
					.set("ASSUNTO", titulo)
					.set("EMAIL", email)
					.set("MIMETYPE", null)
					.set("TIPODOC", null)
					.set("CODUSU", BigDecimal.ZERO)
					.set("NUCHAVE", null)
					.set("CODUSUREMET", null)
					.set("REENVIAR", "N")
					.set("MSGERRO", null)
					.set("CODSMTP", codSmtp)
					.set("DHULTTENTA", null)
					.set("DBHASHCODE", null)
					.set("CODCONTASMS", null)
					.set("CELULAR", null)
					.save();
			return envio.asBigDecimal("CODFILA");
		} finally {
			JapeSession.close(hnd);
		}
	}

	private static BigDecimal anexoEmail(byte[] anexo, String nomeArquivo) throws Exception {
		JapeSession.SessionHandle hnd = null;
		try {
			hnd = JapeSession.open();
			DynamicVO vo = JapeFactory.dao("AnexoMensagem").create()
					.set("NUANEXO", null)
					.set("ANEXO", anexo)
					.set("NOMEARQUIVO", nomeArquivo)
					.set("TIPO", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet")
					.save();
			return vo.asBigDecimal("NUANEXO");
		} finally {
			JapeSession.close(hnd);
		}
	}

	private static void anexoVincEmail(BigDecimal codFila, BigDecimal nuAnexo) throws Exception {
		JapeSession.SessionHandle hnd = null;
		try {
			hnd = JapeSession.open();
			JapeFactory.dao("AnexoPorMensagem").create()
					.set("CODFILA", codFila)
					.set("NUANEXO", nuAnexo)
					.save();
		} finally {
			JapeSession.close(hnd);
		}
	}

	/** ALERTA NA TELA (TSIAVI), MESMO PADRAO DO JOB addAgendaTelemktJob1Dia (QUIMISUL). FALSE SE JA FOI CRIADO HOJE. */
	private static boolean alerta(BigDecimal codUsu, String titulo, String descricao, String dica) {
		JapeSession.SessionHandle hnd = null;
		try {
			hnd = JapeSession.open();
			if (JapeFactory.dao("AvisoSistema").findOne("CODUSU = ? AND TITULO = ? AND DHCRIACAO >= ?",
					codUsu, titulo, inventarioDiarioUtil.hoje()) != null) {
				return false;
			}
			JapeFactory.dao("AvisoSistema").create()
					.set("NUAVISO", null)
					.set("CODUSUREMETENTE", BigDecimal.ZERO)
					.set("CODUSU", codUsu)
					.set("TITULO", titulo)
					.set("DESCRICAO", descricao)
					.set("DHCRIACAO", TimeUtils.getNow())
					.set("IDENTIFICADOR", "PERSONALIZADO")
					.set("IMPORTANCIA", IMPORTANCIA_ALERTA)
					.set("SOLUCAO", dica)
					.set("TIPO", "P")
					.save();
			return true;
		} catch (Exception e) {
			handleException(e, "alerta usuario " + codUsu);
			return false;
		} finally {
			JapeSession.close(hnd);
		}
	}

	private static void handleException(Exception e, String metodo) {
		StringWriter sw = new StringWriter();
		e.printStackTrace(new PrintWriter(sw));
		System.out.println("Erro! inventarioDiarioEmailJob." + metodo + ": " + e.getMessage() + " - " + sw.toString());
	}
}
