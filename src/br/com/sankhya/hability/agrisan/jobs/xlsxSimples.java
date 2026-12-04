package br.com.sankhya.hability.agrisan.jobs;

import java.io.ByteArrayOutputStream;
import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.util.List;
import java.util.zip.ZipEntry;
import java.util.zip.ZipOutputStream;

/**
 * PLANILHA .XLSX MINIMA (UMA ABA), SEM BIBLIOTECA EXTERNA: CABECALHO VERDE CONGELADO E COM FILTRO, BORDAS NAS CELULAS,
 * CONFIGURADA PARA IMPRESSAO (PAISAGEM, AJUSTA NA LARGURA DA FOLHA, REPETE O CABECALHO EM TODAS AS PAGINAS,
 * TITULO NO CABECALHO E "PAGINA X DE Y" NO RODAPE DA FOLHA).
 * CELULA: BigDecimal / Number = NUMERO; QUALQUER OUTRO OBJETO = TEXTO; NULL = VAZIA (COM BORDA, PARA ANOTAR A MAO).
 */
public class xlsxSimples {

	public static byte[] gerar(String nomeAba, String tituloImpressao, String[] cabecalho, double[] larguras,
			List<Object[]> linhas) throws Exception {
		String aba = nomeAba.replaceAll("[\\[\\]\\*\\?/\\\\:]", " ");
		if (aba.length() > 31) aba = aba.substring(0, 31);
		int nCols = cabecalho.length;
		String ultimaCol = col(nCols - 1);
		int ultimaLinha = linhas.size() + 1;

		StringBuilder sd = new StringBuilder();
		sd.append("<row r=\"1\" ht=\"20\" customHeight=\"1\">");
		for (int c = 0; c < nCols; c++) {
			sd.append(celula(c, 1, cabecalho[c], 1));
		}
		sd.append("</row>");
		for (int i = 0; i < linhas.size(); i++) {
			int r = i + 2;
			Object[] l = linhas.get(i);
			sd.append("<row r=\"").append(r).append("\" ht=\"22\" customHeight=\"1\">");
			for (int c = 0; c < nCols; c++) {
				sd.append(celula(c, r, c < l.length ? l[c] : null, 2));
			}
			sd.append("</row>");
		}

		StringBuilder cols = new StringBuilder("<cols>");
		for (int c = 0; c < nCols; c++) {
			double w = larguras != null && c < larguras.length ? larguras[c] : 14;
			cols.append("<col min=\"").append(c + 1).append("\" max=\"").append(c + 1).append("\" width=\"").append(w)
					.append("\" customWidth=\"1\"/>");
		}
		cols.append("</cols>");

		String sheet = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<worksheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
				+ "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">"
				+ "<sheetPr><pageSetUpPr fitToPage=\"1\"/></sheetPr>"
				+ "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" activePane=\"bottomLeft\" state=\"frozen\"/></sheetView></sheetViews>"
				+ cols + "<sheetData>" + sd + "</sheetData>"
				+ "<autoFilter ref=\"A1:" + ultimaCol + ultimaLinha + "\"/>"
				+ "<printOptions horizontalCentered=\"1\"/>"
				+ "<pageMargins left=\"0.3\" right=\"0.3\" top=\"0.6\" bottom=\"0.6\" header=\"0.25\" footer=\"0.25\"/>"
				+ "<pageSetup paperSize=\"9\" orientation=\"landscape\" fitToWidth=\"1\" fitToHeight=\"0\"/>"
				+ "<headerFooter><oddHeader>&amp;C&amp;B" + esc(tituloImpressao) + "</oddHeader>"
				+ "<oddFooter>&amp;LContador: ______________________&amp;RPágina &amp;P de &amp;N</oddFooter></headerFooter>"
				+ "</worksheet>";

		String nomeAbaXml = esc(aba).replace("'", "''");
		String workbook = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<workbook xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" "
				+ "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\">"
				+ "<sheets><sheet name=\"" + esc(aba) + "\" sheetId=\"1\" r:id=\"rId1\"/></sheets><definedNames>"
				+ "<definedName name=\"_xlnm._FilterDatabase\" localSheetId=\"0\" hidden=\"1\">'" + nomeAbaXml + "'!$A$1:$" + ultimaCol + "$" + ultimaLinha + "</definedName>"
				+ "<definedName name=\"_xlnm.Print_Titles\" localSheetId=\"0\">'" + nomeAbaXml + "'!$1:$1</definedName>"
				+ "</definedNames></workbook>";

		String styles = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<styleSheet xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\">"
				+ "<fonts count=\"2\"><font><sz val=\"10\"/><name val=\"Arial\"/></font>"
				+ "<font><b/><sz val=\"10\"/><color rgb=\"FFFFFFFF\"/><name val=\"Arial\"/></font></fonts>"
				+ "<fills count=\"3\"><fill><patternFill patternType=\"none\"/></fill><fill><patternFill patternType=\"gray125\"/></fill>"
				+ "<fill><patternFill patternType=\"solid\"><fgColor rgb=\"FF2E7D36\"/><bgColor indexed=\"64\"/></patternFill></fill></fills>"
				+ "<borders count=\"2\"><border><left/><right/><top/><bottom/><diagonal/></border>"
				+ "<border><left style=\"thin\"><color rgb=\"FF999999\"/></left><right style=\"thin\"><color rgb=\"FF999999\"/></right>"
				+ "<top style=\"thin\"><color rgb=\"FF999999\"/></top><bottom style=\"thin\"><color rgb=\"FF999999\"/></bottom><diagonal/></border></borders>"
				+ "<cellStyleXfs count=\"1\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\"/></cellStyleXfs>"
				+ "<cellXfs count=\"3\"><xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"0\" xfId=\"0\"/>"
				+ "<xf numFmtId=\"0\" fontId=\"1\" fillId=\"2\" borderId=\"1\" xfId=\"0\" applyFont=\"1\" applyFill=\"1\" applyBorder=\"1\"><alignment vertical=\"center\"/></xf>"
				+ "<xf numFmtId=\"0\" fontId=\"0\" fillId=\"0\" borderId=\"1\" xfId=\"0\" applyBorder=\"1\"><alignment vertical=\"center\"/></xf></cellXfs>"
				+ "<cellStyles count=\"1\"><cellStyle name=\"Normal\" xfId=\"0\" builtinId=\"0\"/></cellStyles></styleSheet>";

		ByteArrayOutputStream out = new ByteArrayOutputStream();
		ZipOutputStream zip = new ZipOutputStream(out);
		put(zip, "[Content_Types].xml", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\">"
				+ "<Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/>"
				+ "<Default Extension=\"xml\" ContentType=\"application/xml\"/>"
				+ "<Override PartName=\"/xl/workbook.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml\"/>"
				+ "<Override PartName=\"/xl/worksheets/sheet1.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml\"/>"
				+ "<Override PartName=\"/xl/styles.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml\"/></Types>");
		put(zip, "_rels/.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
				+ "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument\" Target=\"xl/workbook.xml\"/></Relationships>");
		put(zip, "xl/workbook.xml", workbook);
		put(zip, "xl/_rels/workbook.xml.rels", "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"
				+ "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
				+ "<Relationship Id=\"rId1\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet\" Target=\"worksheets/sheet1.xml\"/>"
				+ "<Relationship Id=\"rId2\" Type=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles\" Target=\"styles.xml\"/></Relationships>");
		put(zip, "xl/worksheets/sheet1.xml", sheet);
		put(zip, "xl/styles.xml", styles);
		zip.close();
		return out.toByteArray();
	}

	private static String celula(int c, int r, Object v, int estilo) {
		String ref = col(c) + r;
		if (v == null || v.toString().isEmpty()) {
			return "<c r=\"" + ref + "\" s=\"" + estilo + "\"/>";
		}
		if (v instanceof Number) {
			String n = v instanceof BigDecimal ? ((BigDecimal) v).toPlainString() : v.toString();
			return "<c r=\"" + ref + "\" s=\"" + estilo + "\"><v>" + n + "</v></c>";
		}
		return "<c r=\"" + ref + "\" s=\"" + estilo + "\" t=\"inlineStr\"><is><t xml:space=\"preserve\">" + esc(v.toString()) + "</t></is></c>";
	}

	private static String col(int i) {
		StringBuilder s = new StringBuilder();
		i++;
		while (i > 0) {
			int m = (i - 1) % 26;
			s.insert(0, (char) ('A' + m));
			i = (i - 1) / 26;
		}
		return s.toString();
	}

	private static String esc(String s) {
		return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")
				.replaceAll("[\\x00-\\x08\\x0B\\x0C\\x0E-\\x1F]", " ");
	}

	private static void put(ZipOutputStream zip, String nome, String conteudo) throws Exception {
		zip.putNextEntry(new ZipEntry(nome));
		zip.write(conteudo.getBytes(StandardCharsets.UTF_8));
		zip.closeEntry();
	}
}
