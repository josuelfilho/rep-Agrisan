# Dash HTML5 – Inventário Diário (Agrisan) · Contagem de Estoque

Tela para digitar e conferir as contagens do **inventário diário**. Um job gera cedo a cópia de estoque (TGFCTE,
`SEQUENCIA = 1`) dos produtos que giraram no último dia de trabalho, outro envia o Excel para contagem e o alerta aos
responsáveis, a trava impede movimentar produto da cópia ainda não contado, e esta tela recebe as contagens, gera a
contagem final e o ajuste de estoque.

Recriada a partir do dash **Inventário Horos – Contagem de Estoque** (`rep-horosTintas\dashboard\DASH HTML5 - CONTAGEM ESTOQUE`,
versão 2026-11-25e). Para o funcionamento detalhado (confronto, grade, digitação, controle/lote, + Contagens, contagem
final, desfazer final, ajuste de estoque, licença e chamada dos botões de ação), vale o LEIAME de lá. Aqui ficam só as
diferenças e a instalação na Agrisan.

## Rotina diária (jobs, e-mail, alerta e trava)

| Peça | Classe / arquivo | O que faz |
|---|---|---|
| Preferências | `sql/preferencias_inventario_diario.sql` | Cria as 6 preferências abaixo (MERGE: não sobrescreve valores já configurados) |
| Regra das datas | `actionbutton/inventarioDiarioUtil` | Lê as preferências e a agenda; diz, para cada dia, a data da cópia, da contagem e o período de movimento |
| Job da cópia | `jobs/inventarioDiarioCopiaJob` | Gera a cópia (TGFCTE `SEQUENCIA = 1`) dos produtos que giraram, por empresa da lista |
| Job do e-mail | `jobs/inventarioDiarioEmailJob` + `jobs/xlsxSimples` | E-mail com um Excel por empresa + alerta na tela (TSIAVI) aos responsáveis |
| Trava | `listeners/iteEPJ` (`validaMovimentacaoSemInventario`) | Produto da cópia do dia só movimenta estoque depois de contado hoje |
| Agenda | `actionbutton/salvarAgendaInventario` + botão **Agenda** do dash | Regime (seg-sex / seg-sáb) e feriados, gravados nas preferências |

### Preferências (TSIPAR, CODUSU = 0)

| Chave | Tipo | Descrição | Exemplo |
|---|---|---|---|
| `AD_INVDIAEMP` | Texto | [AGRISAN] Lista de Empresas Inventário Diário (cópia, e-mail e trava) | `1,10,15` |
| `AD_INVDIAEMAIL` | Texto | E-mails que recebem os Excel (separados por `;` ou `,`) | `estoque@...;gerente@...` |
| `AD_INVDIAUSU` | Texto | Códigos dos usuários que recebem o alerta | `184,12` |
| `AD_INVDIAMODEM` | Inteiro | Modelo de e-mail (assunto, corpo e **conta SMTP**) | código do modelo |
| `AD_INVDIAREGIME` | Texto | `SEG-SEX` ou `SEG-SAB` (gravado pela agenda) | `SEG-SEX` |
| `AD_INVDIAFERIAD` | Texto | Feriados `dd/mm/aaaa` (gravado pela agenda) | `25/12/2026,01/01/2027` |

`AD_HBTRMOVSINV` (lógico, já existente) continua ligando/desligando a trava, e o grupo do produto continua precisando de
`AD_VALMOVSEMINV = 'S'`.

### Datas: cópia do último dia de trabalho, contagem hoje

| Dia (seg-sex) | Cópia (data) | Movimento copiado | Contagem |
|---|---|---|---|
| Segunda | sexta | sexta, sábado e domingo | segunda |
| Terça | segunda | segunda | terça |
| Quarta | terça | terça | quarta |
| Quinta | quarta | quarta | quinta |
| Sexta | quinta | quinta | sexta |
| Sábado / domingo / feriado | — | — | sem inventário, sem e-mail, sem trava |

Depois de feriado: cópia do último dia de trabalho antes dele, com o movimento até a véspera (ex.: feriado na quarta →
na quinta, cópia de terça com o movimento de terça e quarta). No regime seg-sáb o sábado é dia de trabalho: sábado conta a cópia de sexta e segunda conta a cópia de
**sábado** (movimento de sábado e domingo). O regime é trocado no botão **Agenda** e vale na hora para os jobs, a trava
e o dash.

**Ponto de atenção (mudou em relação ao pedido)**: o pedido era "segunda = cópia e contagem no mesmo dia". Assim, a cópia
de segunda (movimento de sexta) e a de terça ("cópia de segunda") teriam a **mesma data** e se misturariam na TGFCTE
(a chave é empresa + data; a 2ª seria recusada como "já existe"). Por isso a cópia leva a data do último dia de trabalho:
uma cópia por data, mesmo movimento coberto.

### Job da cópia (`inventarioDiarioCopiaJob`)

* Agendar **cedo, antes de qualquer movimentação** (ex.: 05:00): a cópia é a foto da TGFEST no momento em que roda.
* Produtos: `TGFITE.ATUALESTOQUE <> 0` na empresa do item (`TGFITE.CODEMP`), pela `TGFCAB.DTNEG` do período.
* Linhas: todas as da TGFEST desses produtos na empresa com estoque ≠ 0, mais as zeradas que tiveram movimento no
  período (mesmo local e controle).
* A **1ª contagem não é criada** (decisão: "sem quantidade"): passa a existir quando o contador grava no dashboard. Assim
  o filtro "Não contados", a faixa do dia e a trava sabem quem falta contar.
* Cópia da empresa já existente na data: não gera de novo. Erro no meio: apaga a cópia parcial (pode rodar de novo).
* Empresa sem movimento: sem cópia (e sem trava).

### Job do e-mail (`inventarioDiarioEmailJob`)

* Agendar depois da cópia (ex.: 05:20). Pode rodar de novo: não repete e-mail (mesmo endereço + assunto no dia) nem
  alerta (mesmo usuário + título no dia).
* **E-mail** no padrão do `enviaBoletosByEmail` (Kteli): `MSDFilaMensagem` + `AnexoMensagem` + `AnexoPorMensagem`.
  Assunto, corpo e conta SMTP do modelo `AD_INVDIAMODEM`. Variáveis do modelo: `&{DATA_CONTAGEM}`, `&{DATA_COPIA}`,
  `&{PERIODO_MOVIMENTO}`, `&{RESUMO_EMPRESAS}` (tabela HTML por empresa) e `&{DATAEMISSAO}`. Sem modelo: texto padrão e
  conta SMTP padrão.
* **Excel** (um por empresa, `InventarioDiario_Emp<cód>_Contagem<ddmmaaaa>.xlsx`): Nº, local, produto, descrição,
  referência, grupo, unidade, controle, parceiro e as colunas **Qtd. contada** e **Observação** em branco. Contagem às
  cegas (sem a quantidade da cópia). Pronto para imprimir: A4 paisagem, cabeçalho repetido, título no topo e
  "Contador: ____ / Página X de Y" no rodapé.
* **Alerta** (TSIAVI, entidade `AvisoSistema`) para cada usuário de `AD_INVDIAUSU`: datas
  da cópia e da contagem, situação de cada empresa (itens a contar / sem movimento / **cópia não gerada**), para quem foi o
  e-mail e, na dica, o que fazer. `IMPORTANCIA = 0`, o valor do exemplo enviado (validar se abre como "Urgente" ou fica no sino).

### Trava (`iteEPJ`)

Antes: "produto movimentou ontem e não tem contagem datada de ontem". Agora: empresa do item na lista, produto na
**cópia do dia** (pela agenda) e sem contagem (`SEQUENCIA >= 2`) **com a data de hoje** → bloqueia com a mensagem
"está no inventário diário (cópia de dd/mm, empresa N) e ainda não foi contado hoje". Dia sem trabalho, empresa fora da
lista ou sem cópia no dia: não trava.

### Dashboard

* Ao abrir: lê as preferências, calcula a cópia do dia e **abre direto a contagem do dia** (cópia do último dia de
  trabalho, data da contagem = hoje, mesmo sem contagem gravada ainda).
* **Faixa do dia** (abaixo dos filtros): por empresa da lista, verde = tudo contado, amarelo = `contados/produtos`,
  vermelho = **cópia não gerada**. Clique abre a empresa. Dia sem trabalho: avisa que não há inventário.
* Botão **Agenda**: ano inteiro; clique no dia marca/desmarca feriado; regime seg-sex / seg-sáb; mostra como fica o dia
  de hoje; **Gravar agenda** chama o botão de ação `salvarAgendaInventario` (descarta feriados de antes do ano passado).

## Diferenças em relação ao dash da Horos

| | Horos | Inventário Diário Agrisan |
|---|---|---|
| Imprimir fichas | Botão com visualização A4 das fichas | **Retirado** (botão, código, estilos e ajuda) |
| Rodapé | Contadores (itens, exibidos, contados, divergências) | Mesmos contadores + **Total Estoque**, **Total Cópia** e **Total Contagens** |
| Cópia ao abrir | A última aberta (preferência do navegador) | Sempre a **cópia mais recente** da empresa (a do dia); lista as últimas 90 cópias |
| Classes Java | `br.com.sankhya.hability.horos.actionbutton` | `br.com.sankhya.hability.agrisan.actionbutton` |
| Preferências (localStorage) | `horosContagemEstoque\|pref\|v1` | `agrisanInventarioDiario\|pref\|v1` |

### Totais do rodapé

Calculados sobre os **itens exibidos** (pesquisa e filtros "Com divergências" / "Não contados" aplicados). Para
totalizar um produto ou grupo, use a pesquisa. As somas juntam unidades diferentes quando a lista tem produtos de
unidades diferentes.

* **Total Estoque**: estoque atual do item na `TGFEST` (`SUM(ESTOQUE)` por empresa + local + produto + controle +
  parceiro, todos os `TIPO`), lido junto com a cópia ao abrir/recarregar. Serve para ver quanto o estoque andou depois
  da cópia do dia.
* **Total Cópia**: soma da cópia (`SEQUENCIA = 1`); item que não estava na cópia (tag NOVO) conta zero.
* **Total Contagens**: uma soma por contagem (1ª, 2ª...), com o valor que vale na coluna: item não contado naquela
  contagem vale a anterior (mesma regra da grade e do Ajuste nativo). A contagem em digitação aparece sublinhada e já
  inclui o que foi digitado e ainda não gravado. O tooltip mostra quantos itens têm quantidade em cada contagem.

## Conteúdo

| Arquivo | Uso |
|---|---|
| `..\painelInventarioDiario.zip` | Pacote para o botão **Upload do Pacote HTML5** do Construtor de Dashboards |
| `pacote/` | Mesmo conteúdo do zip, gerado pelo `build.ps1` (CSS e JS **embutidos** no JSP) |
| `pacote/dash_inventarioDiario_Oracle.xml` | XML do gadget (colar na aba **XML**). Sem parâmetros: os filtros ficam na tela |
| `fontes/` | Fontes para manutenção: `inventarioDiario.jsp`, `css/inventarioDiario.css`, `js/inventarioDiario.js` |
| `build.ps1` | Gera `pacote/` e o zip a partir de `fontes/` |

Para alterar: editar em `fontes/` e rodar `powershell -ExecutionPolicy Bypass -File .\build.ps1` na pasta do dash.
Não editar o JSP de `pacote/`. No JS não usar template string com `${`, porque o build recusa.

## Checklist de instalação (configuração e cadastros no Sankhya)

### 1. Campos adicionais
- [ ] TGFCTE (ContagemEstoque) `AD_CONTFINAL`: texto, tamanho 1, aceita nulo (`S` = contagem final)
- [ ] TGFGRU `AD_VALMOVSEMINV` (já existe): `S` nos grupos que entram na trava

### 2. Preferências (TSIPAR, CODUSU = 0)
Script `sql/preferencias_inventario_diario.sql` ou tela Preferências.

| ✓ | Chave | Tipo | Conteúdo |
|---|---|---|---|
| [ ] | `AD_INVDIAEMP` | Texto | Empresas. Ex.: `1,10` |
| [ ] | `AD_INVDIAEMAIL` | Texto | E-mails que recebem o Excel (separados por `;`) |
| [ ] | `AD_INVDIAUSU` | Texto | Usuários que recebem o alerta. Ex.: `184` |
| [ ] | `AD_INVDIAMODEM` | Inteiro | Modelo de e-mail: assunto, corpo e conta SMTP (opcional) |
| [ ] | `AD_INVDIAREGIME` | Texto | `SEG-SEX` ou `SEG-SAB` (gravada pela agenda do dash) |
| [ ] | `AD_INVDIAFERIAD` | Texto | Feriados `dd/mm/aaaa` (gravada pela agenda do dash) |
| [ ] | `AD_HBTRMOVSINV` | Lógico | Já existe: liga/desliga a trava |

### 3. Jar (pacote `br.com.sankhya.hability.agrisan`)
- [ ] `actionbutton`: `inventarioUtil`, `inventarioDiarioUtil`, `gravarContagemItens`, `alterarControleContagem`,
      `incluirItemInventario`, `removerItensInventario`, `gerarContagemFinal`, `desfazerContagemFinal`, `salvarAgendaInventario`
- [ ] `jobs`: `inventarioDiarioCopiaJob`, `inventarioDiarioEmailJob`, `xlsxSimples`
- [ ] `listeners`: `iteEPJ` (evento da TGFITE cadastrado)

### 4. Botões de ação
Instância **ContagemEstoque**, tipo Rotina Java, "Não recarregar nada", classe em
`br.com.sankhya.hability.agrisan.actionbutton.`. Descrição livre (o dash acha o botão pela classe). Nenhum parâmetro
obrigatório. I = Inteiro, D = Data, T = Texto.

| ✓ | Classe | Parâmetros |
|---|---|---|
| [ ] | `gravarContagemItens` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D), NROCONTAGEM (I), ITENS (T) |
| [ ] | `alterarControleContagem` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D), ITENS (T) |
| [ ] | `incluirItemInventario` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D), NROCONTAGEM (I), CODPROD (I), CODLOCAL (I), CONTROLE (T), QTDEST (Decimal) |
| [ ] | `removerItensInventario` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D), ITENS (T) |
| [ ] | `gerarContagemFinal` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D), NROCONTAGEM (I) |
| [ ] | `desfazerContagemFinal` | CODEMP (I), DTCOPIA (D), DTCONTAGEM (D) |
| [ ] | `salvarAgendaInventario` | REGIME (T), FERIADOS (T) |

### 5. Ações agendadas (`br.com.sankhya.hability.agrisan.jobs.`)
| ✓ | Classe | Quando |
|---|---|---|
| [ ] | `inventarioDiarioCopiaJob` | Seg a sáb, 05:00 (antes de qualquer movimentação) |
| [ ] | `inventarioDiarioEmailJob` | Seg a sáb, 05:20 |

Os jobs consultam a agenda: em dia sem trabalho ou feriado não fazem nada.

### 6. Dashboard
- [ ] Construtor de Dashboards: **Upload do Pacote HTML5** com `painelInventarioDiario.zip`
- [ ] Colar `dash_inventarioDiario_Oracle.xml` na aba **XML**
- [ ] Usuários com acesso às telas Contagem de Estoque e Ajuste de Estoque

### 7. Primeiro uso
- [ ] Dash > **Agenda**: escolher o regime, marcar os feriados do ano e **Gravar**
- [ ] Dash > **?**: todos os botões com ID (nenhum "não encontrado")

## Pontos a validar na primeira instalação

Testado só com consultas simuladas no navegador (grade, totais, digitação, pesquisa, ajuda, faixa do dia, agenda).
As classes Java compilam e a regra das datas foi testada isolada; jobs e trava **não rodaram numa base real**. Validar:
1. Consulta principal com o `LEFT JOIN` na TGFEST: conferir o Total Estoque com a consulta de estoque nativa para
   alguns itens (controle vazio = `' '` nas duas tabelas).
2. Os mesmos pontos do LEIAME da Horos: parâmetros dos botões, licença/recurso e gravação pela entidade ContagemEstoque.
3. Script das preferências: colunas obrigatórias da TSIPAR na versão da base.
4. Job da cópia: rodar numa base de teste e comparar a cópia com o estoque (DTVAL / DTFABRICACAO da TGFEST, controle,
   parceiro/terceiros).
5. Job do e-mail: chegada na fila (MSDFilaMensagem) com os anexos, conta SMTP do modelo (sem modelo, CODSMTP fica nulo
   e vale a conta padrão) e abertura do Excel.
6. Alerta TSIAVI com `IMPORTANCIA = 0`: conferir se aparece como "Urgente" (janela) para os usuários; se preferir só no
   sino ("Atenção"), trocar a constante no `inventarioDiarioEmailJob`.
7. Trava: movimentar produto da cópia sem contagem (deve bloquear), depois de contado (deve passar) e em empresa fora
   da lista (deve passar).
8. Próxima etapa (fora deste dash): versão para o inventário normal (mensal, completo, por grupo, por estoque).
