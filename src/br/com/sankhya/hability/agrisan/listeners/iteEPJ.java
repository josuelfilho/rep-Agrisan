package br.com.sankhya.hability.agrisan.listeners;

import java.math.BigDecimal;
import java.sql.ResultSet;

import br.com.sankhya.extensions.eventoprogramavel.EventoProgramavelJava;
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

	/*TRAVA: PRODUTO QUE MOVIMENTOU ONTEM SO PODE MOVIMENTAR HOJE SE TIVER CONTAGEM DE ONTEM*/
	private static void validaMovimentacaoSemInventario(PersistenceEvent event) throws Exception {
		//PARAMETRO GERAL DA TRAVA (NULO/INEXISTENTE = DESLIGADA)
		DynamicVO parametro = JapeFactory.dao(DynamicEntityNames.PARAMETRO_SISTEMA)
				.findOne(" CHAVE = 'HBTRAVMOVSEMINV' ");
		if(parametro == null || !"S".equals(parametro.asString("LOGICO"))) return;

		DynamicVO itemNota = (DynamicVO) event.getVo();
		if(itemNota.asBigDecimalOrZero("ATUALESTOQUE").signum() == 0) return;

		BigDecimal codProd = itemNota.asBigDecimalOrZero("CODPROD");
		DynamicVO produto = JapeFactory.dao(DynamicEntityNames.PRODUTO).findByPK(codProd);
		if(produto == null) return;

		BigDecimal codGrupoProd = produto.asBigDecimalOrZero("CODGRUPOPROD");
		if(codGrupoProd.signum() == 0) return;

		DynamicVO grupoProd = JapeFactory.dao(DynamicEntityNames.GRUPO_PRODUTO).findByPK(codGrupoProd);
		if(grupoProd == null || !"S".equals(grupoProd.asString("AD_VALMOVSEMINV"))) return;

		//SO EXIGE CONTAGEM SE O PRODUTO MOVIMENTOU ONTEM (ENTROU NA COPIA DE ESTOQUE)
		boolean movimentouOntem = existe(event,
				"SELECT 1 FROM TGFITE ITE"
				+ " INNER JOIN TGFCAB CAB ON CAB.NUNOTA = ITE.NUNOTA"
				+ " WHERE ITE.CODPROD = :CODPROD"
				+ " AND ITE.ATUALESTOQUE <> 0"
				+ " AND CAB.DTNEG >= TRUNC(SYSDATE) - 1"
				+ " AND CAB.DTNEG < TRUNC(SYSDATE)", codProd);
		if(!movimentouOntem) return;

		//CONTAGEM DE ONTEM LANCADA PARA O ITEM
		boolean contadoOntem = existe(event,
				"SELECT 1 FROM TGFCTE"
				+ " WHERE CODPROD = :CODPROD"
				+ " AND SEQUENCIA >= 2" //SEQUENCIA 1 = COPIA DO ESTOQUE; 2 EM DIANTE = CONTAGEM INFORMADA
				+ " AND DTCONTAGEM >= TRUNC(SYSDATE) - 1"
				+ " AND DTCONTAGEM < TRUNC(SYSDATE)", codProd);
		if(!contadoOntem) {
			MGEModelException.throwMe(new IllegalStateException("Cód. Produto " + codProd
					+ " movimentou ontem e não foi inventariado. (Serviço: " + nomeServico() + ")"));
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
	private static boolean existe(PersistenceEvent event, String sql, BigDecimal codProd) throws Exception {
		NativeSql query = null;
		ResultSet rset = null;
		try {
			query = new NativeSql(event.getJdbcWrapper());
			query.appendSql(sql + " AND ROWNUM = 1");
			query.setNamedParameter("CODPROD", codProd);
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
