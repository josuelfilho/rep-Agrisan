package br.com.sankhya.hability.agrisan.listeners;

import java.math.BigDecimal;
import java.sql.ResultSet;

import br.com.sankhya.extensions.eventoprogramavel.EventoProgramavelJava;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil;
import br.com.sankhya.hability.agrisan.actionbutton.inventarioDiarioUtil.DiaInventario;
import br.com.sankhya.jape.event.ModifingFields;
import br.com.sankhya.jape.event.PersistenceEvent;
import br.com.sankhya.jape.event.TransactionContext;
import br.com.sankhya.jape.sql.NativeSql;
import br.com.sankhya.jape.vo.DynamicVO;
import br.com.sankhya.jape.wrapper.JapeFactory;
import br.com.sankhya.modelcore.MGEModelException;
import br.com.sankhya.modelcore.util.DynamicEntityNames;
import br.com.sankhya.ws.ServiceContext;

public class iteEPJ implements EventoProgramavelJava{

	@Override
	public void afterDelete(PersistenceEvent arg0) throws Exception {
		// TODO Auto-generated method stub
		
	}

	@Override
	public void afterInsert(PersistenceEvent event) throws Exception {
		preencheProdutoFornecedorXML(event);
	}

	@Override
	public void afterUpdate(PersistenceEvent event) throws Exception {
		DynamicVO itemNota = (DynamicVO) event.getVo();
		if(itemNota.asString("AD_PRODFORNXML") == null) {
			preencheProdutoFornecedorXML(event);
		}	
	}

	@Override
	public void beforeCommit(TransactionContext arg0) throws Exception {
		// TODO Auto-generated method stub
		
	}

	@Override
	public void beforeDelete(PersistenceEvent arg0) throws Exception {
		// TODO Auto-generated method stub
		
	}

	@Override
	public void beforeInsert(PersistenceEvent event) throws Exception {
		validaMovimentacaoSemInventario(event);
	}

	@Override
	public void beforeUpdate(PersistenceEvent event) throws Exception {
		//SO REVALIDA QUANDO MUDA O QUE AFETA A MOVIMENTACAO DE ESTOQUE
		ModifingFields modificados = event.getModifingFields();
		if(modificados.isModifing("CODPROD") || modificados.isModifing("ATUALESTOQUE")
				|| modificados.isModifing("QTDNEG")) {
			validaMovimentacaoSemInventario(event);
		}
	}

	/*TRAVA (INVENTARIO DIARIO): PRODUTO QUE ESTA NA COPIA DO DIA (GERADA PELO inventarioDiarioCopiaJob) SO PODE
	  MOVIMENTAR ESTOQUE DEPOIS DE CONTADO NA CONTAGEM DE HOJE (TGFCTE SEQUENCIA >= 2 NA DATA DE HOJE).
	  - SO EMPRESAS DA PREFERENCIA AD_INVDIAEMP (EMPRESA DO ITEM, TGFITE.CODEMP) E GRUPOS COM AD_VALMOVSEMINV = 'S';
	  - DATA DA COPIA PELA AGENDA (inventarioDiarioUtil): TERCA A SEXTA = ONTEM, SEGUNDA / POS-FERIADO = HOJE;
	  - DIA SEM TRABALHO (FIM DE SEMANA / FERIADO) OU EMPRESA SEM COPIA NO DIA (SEM MOVIMENTO): NAO TRAVA.
	  ANTES: "MOVIMENTOU ONTEM E SEM CONTAGEM DATADA DE ONTEM" (NAO BATIA COM COPIA DE ONTEM + CONTAGEM DE HOJE).*/
	private static void validaMovimentacaoSemInventario(PersistenceEvent event) throws Exception {
		//PARAMETRO GERAL DA TRAVA (NULO/INEXISTENTE = DESLIGADA)
		DynamicVO parametro = JapeFactory.dao(DynamicEntityNames.PARAMETRO_SISTEMA)
				.findOne(" CHAVE = 'AD_HBTRMOVSINV' ");
		if(parametro == null || !"S".equals(parametro.asString("LOGICO"))) return;

		DynamicVO itemNota = (DynamicVO) event.getVo();
		if(itemNota.asBigDecimalOrZero("ATUALESTOQUE").signum() == 0) return;

		BigDecimal codEmp = itemNota.asBigDecimalOrZero("CODEMP");
		if(!inventarioDiarioUtil.empresas().contains(codEmp)) return;

		BigDecimal codProd = itemNota.asBigDecimalOrZero("CODPROD");
		DynamicVO produto = JapeFactory.dao(DynamicEntityNames.PRODUTO).findByPK(codProd);
		if(produto == null) return;

		BigDecimal codGrupoProd = produto.asBigDecimalOrZero("CODGRUPOPROD");
		if(codGrupoProd.signum() == 0) return;

		DynamicVO grupoProd = JapeFactory.dao(DynamicEntityNames.GRUPO_PRODUTO).findByPK(codGrupoProd);
		if(grupoProd == null || !"S".equals(grupoProd.asString("AD_VALMOVSEMINV"))) return;

		//DIA SEM TRABALHO: NAO HA INVENTARIO DIARIO
		DiaInventario inv = inventarioDiarioUtil.agenda().diaInventario(inventarioDiarioUtil.hoje());
		if(inv == null) return;

		//SO EXIGE CONTAGEM SE O PRODUTO ESTA NA COPIA DO DIA (MOVIMENTOU NO ULTIMO DIA DE TRABALHO)
		boolean naCopia = existe(event,
				"SELECT 1 FROM TGFCTE"
				+ " WHERE CODEMP = :CODEMP AND CODPROD = :CODPROD"
				+ " AND SEQUENCIA = 1" //SEQUENCIA 1 = COPIA DO ESTOQUE
				+ " AND DTCONTAGEM = :DTCOPIA", "CODEMP", codEmp, "CODPROD", codProd, "DTCOPIA", inv.dtCopia);
		if(!naCopia) return;

		//CONTAGEM DE HOJE LANCADA PARA O PRODUTO (QUALQUER LOCAL / CONTROLE)
		boolean contadoHoje = existe(event,
				"SELECT 1 FROM TGFCTE"
				+ " WHERE CODEMP = :CODEMP AND CODPROD = :CODPROD"
				+ " AND SEQUENCIA >= 2" //2 EM DIANTE = CONTAGEM INFORMADA
				+ " AND DTCONTAGEM = :DTCONT", "CODEMP", codEmp, "CODPROD", codProd, "DTCONT", inv.dtContagem);
		if(!contadoHoje) {
			MGEModelException.throwMe(new IllegalStateException("Cód. Produto " + codProd
					+ " está no inventário diário (cópia de " + inventarioDiarioUtil.fmt(inv.dtCopia) + ", empresa " + codEmp
					+ ") e ainda não foi contado hoje. Lance a contagem no dashboard Inventário Diário. (Serviço: " + nomeServico() + ")"));
		}
	}

	/*NOTA IMPORTADA PELO PORTAL XML (TGFIXN): GRAVA cProd - xProd DO ITEM DO XML NO CAMPO AD_PRODFORNXML.
	  O ITEM DO XML E LOCALIZADO PELO nItem = SEQUENCIA DO ITEM NA NOTA.
	  NAO BLOQUEIA A INCLUSAO DO ITEM EM CASO DE ERRO (APENAS REGISTRA NO LOG)*/
	private static final int TAM_PRODFORNXML = 100;

	private static void preencheProdutoFornecedorXML(PersistenceEvent event) {
		DynamicVO itemNota = (DynamicVO) event.getVo();
		BigDecimal nuNota = itemNota.asBigDecimal("NUNOTA");
		BigDecimal sequencia = itemNota.asBigDecimal("SEQUENCIA");
		if(nuNota == null || sequencia == null) return;

		NativeSql query = null;
		ResultSet rset = null;
		try {
			//1. BUSCA cProd/xProd DO ITEM NO XML IMPORTADO
			query = new NativeSql(event.getJdbcWrapper());
			query.setNamedParameter("NUNOTA", nuNota);
			query.setNamedParameter("SEQUENCIA", sequencia);
			query.appendSql("SELECT TRIM(XT.CPROD) AS CPROD, TRIM(XT.XPROD) AS XPROD\n"
					+ "FROM TGFCAB CAB\n"
					+ "INNER JOIN TGFIXN IXN ON IXN.NUMNOTA = CAB.NUMNOTA AND IXN.CHAVEACESSO = CAB.CHAVENFE\n"
					+ "CROSS JOIN XMLTABLE('/nfeProc/NFe/infNFe/det' PASSING XMLTYPE(IXN.XML) COLUMNS\n"
					+ "    NITEM VARCHAR2(10) PATH '@nItem',\n"
					+ "    CPROD VARCHAR2(100) PATH 'prod/cProd',\n"
					+ "    XPROD VARCHAR2(200) PATH 'prod/xProd'\n"
					+ ") XT\n"
					+ "WHERE CAB.NUNOTA = :NUNOTA\n"
					+ "AND IXN.XML IS NOT NULL\n"
					+ "AND TO_NUMBER(TRIM(XT.NITEM) DEFAULT NULL ON CONVERSION ERROR) = :SEQUENCIA\n"
					+ "AND ROWNUM = 1");
			rset = query.executeQuery();
			if(!rset.next()) return; //NAO E NOTA DO PORTAL XML OU ITEM NAO ENCONTRADO NO XML

			String prodFornXML = concatena(rset.getString("CPROD"), rset.getString("XPROD"));
			rset.close(); rset = null;
			NativeSql.releaseResources(query); query = null;
			if(prodFornXML == null) return;

			//2. GRAVA NO ITEM
			query = new NativeSql(event.getJdbcWrapper());
			query.setNamedParameter("NUNOTA", nuNota);
			query.setNamedParameter("SEQUENCIA", sequencia);
			query.setNamedParameter("AD_PRODFORNXML", prodFornXML);
			//SUBSTRB: O CAMPO E VARCHAR2(100) EM BYTES E A DESCRICAO PODE TER ACENTOS
			query.appendSql("UPDATE TGFITE SET AD_PRODFORNXML = TRIM(SUBSTRB(:AD_PRODFORNXML, 1, " + TAM_PRODFORNXML + "))"
					+ " WHERE NUNOTA = :NUNOTA AND SEQUENCIA = :SEQUENCIA");
			query.executeUpdate();
		} catch(Exception e) {
			System.out.println("Erro! preencheProdutoFornecedorXML NU " + nuNota + " SEQ " + sequencia
					+ ": " + e.getMessage());
			e.printStackTrace();
		} finally {
			try { if(rset != null) rset.close(); } catch(Exception ignore) {}
			NativeSql.releaseResources(query);
		}
	}

	/*MONTA "cProd - xProd" LIMITADO AO TAMANHO DO CAMPO. NULL SE AMBOS VAZIOS*/
	private static String concatena(String cProd, String xProd) {
		boolean temCod = cProd != null && !cProd.isEmpty();
		boolean temDesc = xProd != null && !xProd.isEmpty();
		if(!temCod && !temDesc) return null;
		String valor = temCod && temDesc ? cProd + " - " + xProd : (temCod ? cProd : xProd);
		return valor.length() > TAM_PRODFORNXML ? valor.substring(0, TAM_PRODFORNXML) : valor;
	}

	/*RETORNA TRUE SE A CONSULTA RETORNAR AO MENOS UMA LINHA*/
	private static boolean existe(PersistenceEvent event, String sql, Object... paramsNomeValor) throws Exception {
		NativeSql query = null;
		ResultSet rset = null;
		try {
			query = new NativeSql(event.getJdbcWrapper());
			query.appendSql(sql + " AND ROWNUM = 1");
			for(int i = 0; i < paramsNomeValor.length; i += 2) {
				query.setNamedParameter((String) paramsNomeValor[i], paramsNomeValor[i + 1]);
			}
			rset = query.executeQuery();
			return rset.next();
		} finally {
			if(rset != null) rset.close();
			NativeSql.releaseResources(query);
		}
	}

	/*NOME DO SERVICO QUE ESTA GRAVANDO A NOTA (TELA, IMPORTACAO, JOB...). "SEM CONTEXTO" QUANDO NAO HA ServiceContext*/
	private static String nomeServico() {
		ServiceContext sc = ServiceContext.getCurrent();
		if(sc == null || sc.getServiceName() == null) return "SEM CONTEXTO";
		return sc.getServiceName();
	}
}
