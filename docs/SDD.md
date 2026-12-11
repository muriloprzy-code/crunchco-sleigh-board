# SDD — CrunchCo Supply Chain Contest (InterSystems IRIS)

Nov 27, 2026 · Murilo

Este documento especifica **Sleigh Board**: uma única aplicação open source em InterSystems IRIS que resolve as quatro tarefas do concurso (KPI de fornecedor, API de lote a vencer, alerta de umidade e painel) sobre o InterSystems Supply Chain Orchestrator (SCO). O Claude Code deve usá-lo como fonte de verdade: tudo o que está aqui é requisito; o que não está, não se implementa.

## 1. Visão geral

**Persona.** Sam, gerente do armazém regional da CrunchCo Distribution, que monta cestas de presente de fim de ano com biscoitos, chocolates, bengalas de doce, pão de gengibre, nozes e casca de hortelã. Em dezembro ele não tem tempo de explorar dados: precisa abrir uma tela e saber o que fazer na segunda-feira de manhã.

**Problemas que o produto ataca**

1. Fornecedores que entregam depois da data prometida.
2. Estoque que vence antes de ser embalado.
3. Umidade alta que deixa biscoitos moles e bengalas pegajosas.

**Critério de sucesso (o que os juízes perguntam):** Sam usaria isto numa segunda-feira de dezembro? Portanto, cada tela e cada endpoint deve responder a uma decisão concreta (qual fornecedor cobrar, qual lote embalar primeiro, onde proteger o estoque), e não apenas exibir números.

**Data de referência do dataset:** sexta-feira, 11/12/2026. O que vem antes já aconteceu; depois dessa data há pedidos em aberto e previsão de demanda até 31/01/2027. Toda lógica de "hoje" deve usar uma data de referência configurável (padrão `2026-12-11`), nunca o relógio do sistema.

## 2. Regras do concurso (inegociáveis)

Se qualquer decisão técnica conflitar com esta lista, a lista vence.

| # | Regra | Como verificar |
| --- | --- | --- |
| R1 | Aplicação 100% funcional, não um wrapper de biblioteca de outra linguagem nem cópia de app existente | Revisão manual |
| R2 | Código aberto em GitHub ou GitLab, publicado como app no Open Exchange | Link público |
| R3 | Rodar sobre a imagem `intersystems/supplychainorchestrator-community:2026.1-1.7.3` (confirmar o nome exato do repositório no Open Exchange) | `docker compose up` sobe tudo |
| R4 | README em inglês, com TL;DR no topo, passo a passo de instalação e demo em vídeo ou descrição de funcionamento | Seguir o README do zero em máquina limpa |
| R5 | README do GitHub e da página do Open Exchange com o mesmo conteúdo, sem contradições | Diff entre os dois |
| R6 | Máximo de 3 submissões por desenvolvedor | — |
| R7 | Equipe (se houver): links dos perfis da Developer Community de todos no README | — |
| R8 | Tabela de Bônus no README para reivindicar o Bônus de Tecnologia (requisitos publicados em 04/12; ver seção 13) | Tabela no README conforme a seção 13 |

**Datas** (todas terminam 23h59, horário do leste dos EUA)

| Data | Marco |
| --- | --- |
| 07/12/2026 | Início do concurso |
| 20/12/2026 | **Último dia para alterar código** (inclusive o que dará bônus) |
| 21/12/2026 | Início da votação; só é possível adicionar artigo ou vídeo |
| 27/12/2026 | Fim da votação |

A organização avalia complexidade e utilidade antes de aprovar a submissão, e a decisão é final. Isso reforça a decisão de entregar um produto único e profundo, em vez de quatro demos rasas.

## 3. Idioma, premissas e Fase 0

**Idioma.** Este spec está em português. Tudo o que sair do repositório é em **inglês**: código, nomes de classes e campos, comentários, mensagens de erro, textos do painel e da API, README, commits e documentação.

**Stack obrigatória.** ObjectScript e SQL do IRIS, `%CSP.REST` para a API, IRIS BI (cubos e KPIs) para análises e painel, Interoperability (Ens) para a integração de umidade, IPM (`module.xml`) e Docker Compose sobre a imagem do SCO, `%UnitTest` para testes. Python só entra como Embedded Python, dentro do IRIS, em um ponto pequeno e útil definido na seção 13 (bônus); nenhum componente em Node ou outra linguagem faz parte do produto.

**Decisões já tomadas**

| Decisão | Valor |
| --- | --- |
| Escopo | As 4 tarefas em um único produto (painel consome KPI, API e alerta) |
| Painel | Página web própria servida pelo IRIS (HTML, CSS e JavaScript puro, sem build nem framework), com os cubos e KPIs do IRIS BI por trás. Até 09/12/2026 era o dashboard nativo do IRIS BI; ver as decisões de 09 e 10/12/2026 na Etapa 6 |
| Fonte de umidade | Open-Meteo (gratuita, sem chave de API) |
| Limite de umidade | 70% (configurável) |
| Data de referência | 2026-12-11 (configurável) |
| Equipe | Solo (assumido; ajustar se mudar) |

**Premissas a validar.** Eu não tive acesso ao dataset nem ao app `sc-developer-contest-setup` no Open Exchange. Todo nome de classe, tabela, cubo ou campo do SCO citado neste documento é uma **suposição** até a Fase 0 confirmá-lo.

### Fase 0: descoberta (obrigatória, antes de qualquer código)

O Claude Code deve, nesta ordem:

1. Subir a imagem do SCO Community Edition e instalar o app `sc-developer-contest-setup` (dataset de 20/11/2026 a 31/01/2027).
2. Listar as tabelas SQL do SCO e documentar, em `docs/DATA_DISCOVERY.md`, cada tabela relevante com colunas, tipos, chaves e contagem de linhas: pedidos de compra, remessas de suprimentos, inventário e lotes, pedidos de venda, produtos, fornecedores, localizações.
3. Identificar como o SCO modela: data prometida vs. data real de entrega, lote e data de validade, status de pedido (aberto, atrasado, entregue), e a localização (coordenadas ou endereço) do armazém.
4. Verificar o que o SCO já oferece: cubos analíticos existentes, KPIs, dashboard de exemplo, API REST e o módulo de Gestão de Problemas (como criar um problema por código).
5. Confirmar a data de referência real do dataset e se há dados inconsistentes (datas nulas, lotes sem validade, entregas parciais).
6. Atualizar este spec com os nomes reais e **parar para o autor revisar** as divergências antes da Fase 1.

### Resultado da Fase 0 (07/12/2026): nomes reais e divergências

Detalhes, contagens e SQL em `docs/DATA_DISCOVERY.md`; bugs candidatos em `docs/SCO_BUGS.md`. Itens marcados **[Qn]** foram decididos pelo autor em 07/12/2026 (seção 8 do DATA_DISCOVERY).

**Decisões aprovadas (07/12/2026)**

| # | Decisão |
| --- | --- |
| Q1 | F1: data prometida = `SupplyShipment.requestedTimeOfArrival` (= `PurchaseOrder.requestedDeliveryDate`) |
| Q2 | F1 e F4.3: comparar datas por dia (`DATE()`), não por timestamp |
| Q3 | F4.3: total = pedidos com `committedShipDate <= data de referência`, enviados ou não; enviados com data prometida futura ficam fora |
| Q4 | F4.2: `NearExpiryStockPct` por quantidade (não há custo) |
| Q5 | KPIs como classes `%DeepSee.KPI` para o painel, e `OnTimeDelivery` também registrado como KPI de Negócio do SCO (`KpiDefinition`) |
| Q6 | Namespace `SC`; hosts do F3 adicionados à `SC.Core.BP.SCDefaultProduction` de forma idempotente, sem alterar itens do SCO |
| Q7 | F2: `batchId` = `uid` do `ProductInventory`; devolver também `lotNumber` quando houver |
| Q8 | F2.4: limite inclusivo por dia (`DATE(expirationDate) >= referência + 21`) |
| Q9 | F3.6: descrição curta (até 128 caracteres) e lista completa de produtos em `issueData` |
| Q10 | IPM instalado no Dockerfile a partir de uma release fixa baixada no build |
| Q11 (Etapa 2) | Dataset próprio num armazém separado, `LOC-TEST-001`; F1, F2 e o painel filtram pelo armazém configurado (`WarehouseLocationId`, padrão `LOC-WARE-001`) |
| Q12 (Etapa 2) | Atraso médio e P90 contam só as entregas atrasadas |
| Q13 (Etapa 4) | F3: o alerta abre quando a umidade atual OU a máxima prevista nas próximas 48 h atinge o limite; fecha quando as duas voltam ao normal |
| Q14 (Etapa 4) | F3.3: abre com umidade >= limite (70%); fecha com as duas < limite - 5 (65%) |
| Q15 (Etapa 4) | F3.6: produtos sensíveis padrão = todos os biscoitos e as bengalas: `PART001`, `PART003`, `PART004`, `PART005`, `PART006` (configurável em `SensitiveProducts`) |
| Q16 (Etapa 5) | F4.3: pedido incompleto (`Open`, `PartialShip`) com data prometida já passada é atrasado, mesmo que uma parte tenha saído no prazo |
| Q17 (Etapa 5) | F4.3: pedido incompleto com data prometida hoje ou depois fica fora do total e aparece à parte como pendente |
| Q18 (Etapa 5) | F4.1/F4.2: faixas com o limite do F2 (exatamente 21 dias = "21 to 45 days"); o estoque vencido entra no total do `NearExpiryStockPct` e aparece à parte |
| Q20 (F5) | Horizonte das faltas: pedidos de venda em aberto (`Open`, `PartialShip`) com linhas sem envio e data prometida até referência + `ShortageHorizonDays` (7), incluindo os já atrasados |
| Q21 (F5) | Disponível = estoque elegível pela regra do F2 (quantidade > 0, validade >= referência + 21 dias). Chegando = remessas em trânsito (status `Shipped`, sem `actualTimeOfArrival`) com `estimatedTimeOfArrival` até o fim do horizonte, supostas frescas (sem validade conhecida). Remessa com ETA já vencida conta a partir da data de referência e é "atrasada" |
| Q22 (F5) | Alocação das cestas: data prometida, depois pedido e linha. A linha sai na data prometida (ou na referência, se já passou) e usa, em FEFO, só o que já chegou até esse dia e ainda tem 21 dias de validade nesse dia. Cada linha é montada inteira ou não é: PRONTA (só estoque), ESPERANDO (precisa de remessa em trânsito que chega a tempo) ou EM RISCO (falta peça; nada é reservado). O pedido fica com o pior status das linhas; a primeira peça em falta (por id) é a que bloqueia |
| Q23 (F5) | "Usar ou perder": consumo diário = plano de demanda (quantidade / dias do período) x receita; um lote deixa de servir na data de validade - 21 dias; o que sobra nele nesse dia está em risco |
| Q24 (F5) | Reposição: elegível + em trânsito + pedido de compra em aberto ainda não enviado abaixo do `quantityLowerThreshold` do SCO; sugestão = `quantityUpperThreshold` - esse total |
| Q25 (F5) | Lista de ligações, por fornecedor: remessas em trânsito com ETA antes da referência e linhas de pedidos de compra em aberto com entrega solicitada (do cabeçalho; a linha não tem data no dataset) antes da referência e não totalmente enviadas. Primeiro quem tem mais cestas esperando as peças que ele atrasou, depois mais unidades atrasadas. No dataset, nenhuma linha de compra em aberto está atrasada; as 48 remessas com ETA vencida são o sinal real |
| Q19 (Etapa 5) | F4.7: limites de cor: pedidos em dia OK >= 95%, ATENÇÃO >= 85%; estoque perto do vencimento OK <= 20%, ATENÇÃO <= 35% (configuráveis) |

**Nomes reais (substituem as suposições deste spec)**

| Conceito no spec | Nome real no SCO |
| --- | --- |
| Pedidos de compra / linhas | `SC_Data.PurchaseOrder` / `SC_Data.PurchaseOrderLine` (classes `SC.Data.*`) |
| Remessas de suprimentos / linhas | `SC_Data.SupplyShipment` / `SC_Data.SupplyShipmentLine` (1 remessa = 1 PO) |
| Data real de entrega | `SupplyShipment.actualTimeOfArrival` |
| Data prometida | `SupplyShipment.requestedTimeOfArrival` (= `PurchaseOrder.requestedDeliveryDate`) ou `committedTimeOfArrival` **[Q1]** |
| Lote e validade | `SC_Data.ProductInventory`: 1 linha = 1 lote; id do lote = `uid` (`lotNumber` vazio) **[Q7]**; `expirationDate` (timestamp) |
| Item | `productId` (`PART001`-`PART016` têm estoque; cestas `PROD001`-`PROD008` não) |
| Pedidos de venda | `SC_Data.SalesOrder` (`committedShipDate`), `SalesOrderLine`, `SalesShipment` (`actualShipDate`), `SalesShipmentLine` |
| Status | `orderStatus`: `Open`, `PartialShip`, `FullShip`, `Closed`; remessas: `Shipped`, `Delivered`. Não existe status "atrasado" |
| Armazém | `SC_Data.Location` `LOC-WARE-001`, Harrisburg, PA; coordenadas só no texto `coordinates` = `"40.264070, -76.795410"` |
| Problema (F3) | `SC.Data.Issue` / `SC_Data.Issue`; criação via `SC.Core.API.Data.IssueApiImpl.CreateIssue` ou `POST /api/SC/scdata/v1/issues` |
| KPI de Negócio do SCO | `SC.Core.Analytics.KPI.KpiDefinition` via `POST /api/SC/scbi/v1/kpi/definitions` (não é `%DeepSee.KPI`) **[Q5]** |
| Cubos do SCO | `SC.Core.Analytics.Cube.*`: `SupplyShipmentCube`, `ProductInventoryCube`, `SalesOrderCube`, `SalesOrderLineCube` e outros |
| Produção | `SC.Core.BP.SCDefaultProduction`, já rodando no namespace `SC` |

**Divergências e ajustes**

1. O dataset não vem carregado: o instalador deve carregá-lo com `SC.Core.Util.DataLoader.LoadData(dir)` (a carga é parte da instalação, não escrita de dados mestres pelo app).
2. IPM não vem na imagem: a Etapa 1 instala no Dockerfile **[Q10]**. Embedded Python existe (Python 3.12.3).
3. A imagem do SCO tem servidor web próprio na porta 52773 (o setup do concurso só não publica essa porta e usa um `webgateway` à parte). Nosso compose publica 52773 direto, sem `webgateway` (corrigido na Etapa 1).
12. O manifesto do IPM é `module.xml`, não `module.json`: o IPM 0.10.11 só lê `module.xml` (Etapa 1).
4. F1: o `SupplyShipmentCube` só tem `%COUNT` e usa o relógio do sistema para remessas não entregues; o F1 precisa de cubo próprio. Comparar datas por dia **[Q2]**.
5. F2: só há 1 localização; validades distintas por item (o desempate F2.6 só é testável com o dataset próprio); um lote com quantidade 0.
6. F3: só uma produção roda por namespace; proposta de usar o namespace `SC` e adicionar os hosts à produção do SCO **[Q6]**. `Issue.description` tem 128 caracteres **[Q9]**.
7. F4.2: produtos sem custo; usar quantidade **[Q4]**. O `ProductInventoryCube` usa o relógio do sistema e janela de 7 dias; F4.1 precisa de cubo próprio com a data de referência.
8. F4.3: o `SalesOrderCube` classifica envio no próprio dia como atrasado (BUG-1); calcular por SQL/cubo próprio. Pedidos enviados com data prometida futura **[Q3]**.
9. F4.4: o `SalesOrderLineCube` do SCO serve como está (receita total 361.968,39 USD).
10. Data de referência confirmada: 11/12/2026.
11. Ideia DPI-I-767 reconferida em 07/12/2026: Community Opportunity, 6 votos, sem implementação anunciada.

## 4. Escopo

O produto é um único app IRIS em que as três primeiras tarefas alimentam a quarta: o painel mostra o KPI de fornecedores, o próximo lote a embalar e os alertas de umidade em uma tela.

| Dentro do escopo | Fora do escopo |
| --- | --- |
| KPI de entrega pontual por fornecedor (F1) | Frontend web customizado (React, Angular etc.) |
| API REST do próximo lote a vencer (F2) | Autenticação de usuários além do padrão do IRIS |
| Coleta de umidade e alerta como problema do SCO (F3) | Previsão de demanda ou otimização de compras |
| Painel com KPIs de estoque, pedidos e receita (F4) | Escrita nos dados mestres do SCO (só leitura, exceto problemas) |
| Testes automatizados, README, vídeo e módulo IPM | Suporte a vários armazéns ou fusos horários |

**Princípios de produto**

1. Cada número no painel leva a uma ação de Sam: cobrar um fornecedor, embalar um lote, proteger um produto.
2. Funciona com os dados fornecidos, sem configuração manual além do `docker compose up`.
3. Reproduzível: com a data de referência fixa, os resultados são determinísticos e verificáveis nos testes.
4. Reaproveita o que o SCO já tem (cubos, KPIs, problemas) em vez de recriar.

## 5. Arquitetura e estrutura do repositório

**Diagrama (em texto):** o dataset do SCO alimenta F1 (cubo e KPI de fornecedor) e F2 (API REST do próximo lote). A Open-Meteo, ou a fixture offline, alimenta F3 (produção de Interoperability para alerta de umidade). F3 abre problemas na Gestão de Problemas do SCO. F1, F2 e F3 alimentam F4, a página Sleigh Board. F1, F2 e F3 ficam dentro de um único módulo IPM.

F1, F2 e F3 são serviços independentes dentro de um único módulo IPM. O painel (F4, a página Sleigh Board) é o único consumidor dos três; a API F2 também fica disponível para uso externo. Os nomes dos pacotes abaixo são propostos e seguem o prefixo `CrunchCo`; os nomes das classes do SCO serão confirmados na Fase 0.

```
crunchco-sleigh-board/
├── module.xml                  # IPM manifest
├── Dockerfile
├── docker-compose.yml          # SCO image + app, one command
├── README.md                   # English, TL;DR first
├── CLAUDE.md                   # section 12 of this spec
├── bi/                         # Power BI report, theme and screenshots (BI bonus)
├── docs/
│   ├── DATA_DISCOVERY.md       # phase 0 output
│   ├── openapi.yaml
│   └── IDEAS.md
├── data/
│   └── humidity_fixture.csv    # offline demo and tests
├── src/CrunchCo/
│   ├── Config.cls              # reference date, thresholds, intervals
│   ├── Installer.cls           # one-shot setup
│   ├── Supplier/               # F1: cube, KPI
│   ├── Batch/                  # F2: REST dispatch + service
│   ├── Humidity/               # F3: production, BS, BO, BP, table
│   ├── Dashboard/              # F4: inventory/sales cubes, KPIs
│   ├── Board/                  # F4: the Sleigh Board page and its data
│   └── BI/                     # SQL views of the cubes for Power BI (BI bonus)
└── tests/CrunchCo/Test/        # %UnitTest classes per feature
```

**Decisões de arquitetura**

1. Namespace próprio ou o do SCO: decidir na Fase 0 conforme o que a imagem do SCO permitir; documentar a escolha.
2. A lógica de negócio fica em classes de serviço (`Batch.Service`, `Supplier.Metrics`); a API REST e os KPIs são camadas finas sobre elas, para testar sem HTTP.
3. Configuração em uma única classe `Config`: data de referência, janela de 21 dias, limite de umidade, meta de pontualidade, modo da fonte de umidade (`offline` ou `live`).
4. Instalação idempotente: rodar duas vezes não duplica cubos, produção ou aplicações web.

## 6. F1: KPI de entrega pontual do fornecedor

**Objetivo.** Sam vê, por fornecedor, quantas entregas chegaram depois da data prometida e qual o atraso médio, para decidir de quem cobrar ou a quem trocar o pedido.

**SCO usado:** Cubo Analítico e KPIs de Negócio, sobre pedidos de compra e remessas de suprimentos.

**Definição (a confirmar na Fase 0 com os campos reais)**

- Uma entrega está **no prazo** se `data real de entrega <= data prometida`.
- Considerar apenas remessas já ocorridas (até a data de referência). Pedidos em aberto entram numa medida à parte, "em risco" (data prometida já passou e nada chegou).
- `OnTimeRate = entregas no prazo / entregas totais`, por fornecedor e por período.

**Requisitos**

| ID | Requisito | Critério de aceite |
| --- | --- | --- |
| F1.1 | Cubo (ou extensão do cubo do SCO) com fatos de entrega e dimensões fornecedor, produto, mês e semana | MDX retorna entregas por fornecedor sem erro |
| F1.2 | Medidas: total de entregas, entregas no prazo, entregas atrasadas, dias de atraso médio e máximo | Valores batem com uma consulta SQL de referência |
| F1.3 | KPI `OnTimeDelivery` (`%DeepSee.KPI`) com meta (padrão 90%) e faixas verde, amarelo e vermelho | Aparece no painel com a cor correta |
| F1.4 | Lista dos 5 piores fornecedores, ordenada por taxa de pontualidade e depois por dias de atraso | Ordem verificada em teste |
| F1.5 | Fornecedores sem entregas no período não aparecem como 0%, e sim como "sem dados" | Caso de teste dedicado |

**Casos de borda:** entrega parcial, remessa sem data real, data real anterior ao pedido (dado inconsistente: registrar e excluir do cálculo), fornecedor com apenas uma entrega.

## 7. F2: API do próximo lote a vencer

**Objetivo.** A equipe do armazém pergunta "qual lote de X eu embalo agora?" e recebe o lote mais antigo ainda bom para envio (regra FEFO: first expired, first out).

**SCO usado:** dados de inventário do SCO e API REST do IRIS (`%CSP.REST`).

**Regra de negócio**

1. Considerar apenas lotes do item com quantidade em estoque maior que zero.
2. Excluir lotes **vencidos** (`validade < hoje`).
3. Excluir lotes com validade **dentro das próximas 3 semanas** (`validade < hoje + 21 dias`), pois não dão tempo de enviar à loja.
4. Dos que restam, retornar o de menor validade. Empate: o de menor quantidade, depois o de menor código de lote (determinístico).
5. "Hoje" = data de referência configurável (padrão 2026-12-11). Janela de 21 dias também configurável.

**Contrato (proposto)**

| Item | Valor |
| --- | --- |
| Rota | `GET /crunchco/api/v1/items/{itemId}/next-batch` |
| Parâmetro opcional | `asOf=YYYY-MM-DD` (sobrescreve a data de referência, útil em testes) |
| 200 | `{ "itemId", "batchId", "expirationDate", "daysToExpire", "quantityOnHand", "location" }` |
| 404 `NO_ELIGIBLE_BATCH` | Item existe, mas nenhum lote atende às regras; corpo lista quantos foram excluídos por vencimento e por prazo curto |
| 404 `ITEM_NOT_FOUND` | Item inexistente |
| 400 | `asOf` inválido |

Erros seguem um formato único `{ "error": { "code", "message" } }`. Documentar a API com um arquivo OpenAPI (`docs/openapi.yaml`) e exemplos `curl` no README.

**Critérios de aceite**

| ID | Cenário | Resultado |
| --- | --- | --- |
| F2.1 | Item com 3 lotes válidos | Retorna o de menor validade |
| F2.2 | Menor lote já venceu | Ignorado; retorna o seguinte |
| F2.3 | Menor lote vence em 10 dias | Ignorado (menos de 21 dias) |
| F2.4 | Lote vence exatamente em 21 dias | Elegível (limite inclusivo; confirmar com o autor) |
| F2.5 | Todos os lotes excluídos | 404 `NO_ELIGIBLE_BATCH` |
| F2.6 | Dois lotes com mesma validade | Desempate determinístico |

A consulta deve usar SQL parametrizado, nunca concatenar `itemId`.

## 8. F3: Alertas de umidade

**Objetivo.** Sam é avisado antes de a umidade estragar biscoitos e bengalas de doce, a tempo de mover ou cobrir o estoque sensível.

**SCO usado:** Integração de Dados, KPIs de Negócio e Gestão de Problemas.

**Fluxo**

1. Uma produção de Interoperability tem um *Business Service* com chamada periódica (padrão 1 hora; configurável).
2. Um *Business Operation* HTTP consulta a Open-Meteo (`relative_humidity_2m`, atual e previsão das próximas 24 a 48 horas) para as coordenadas do armazém.
3. As leituras são gravadas em uma tabela `HumidityReading` (timestamp, localização, umidade relativa, origem: observado ou previsto).
4. Um *Business Process* compara com o limite (padrão 70%) e, se excedido, abre um **problema** na Gestão de Problemas do SCO descrevendo local, valor, horário e produtos sensíveis em estoque.
5. Um KPI `WarehouseHumidity` expõe a umidade atual, a máxima prevista e o estado do alerta para o painel.

**Requisitos**

| ID | Requisito | Critério de aceite |
| --- | --- | --- |
| F3.1 | Coordenadas do armazém vêm dos dados do SCO; se ausentes, de configuração com valor padrão documentado | Teste com e sem coordenadas |
| F3.2 | Limite e intervalo configuráveis em uma classe de configuração única | Alterar o limite muda o alerta sem recompilar |
| F3.3 | Um alerta por episódio: enquanto a umidade continua acima do limite, não abrir problemas duplicados; fechar ou atualizar quando voltar ao normal (com histerese de 5 pontos) | Teste com série sintética |
| F3.4 | Falha da API externa não derruba a produção: registra erro, mantém a última leitura e marca o KPI como "desatualizado" | Teste com resposta simulada de erro |
| F3.5 | **Modo offline determinístico:** um arquivo de fixture com leituras permite a demo e os testes sem internet | `docker compose up` funciona sem rede |
| F3.6 | O texto do problema lista os produtos sensíveis em estoque (biscoitos, bengalas, pão de gengibre; lista configurável) | Conteúdo verificado em teste |

O dataset é de 2026 e a data de referência é fixa; por isso, o modo offline (F3.5) é o caminho principal da demo e a chamada real à Open-Meteo é um modo "live" opcional. O README deve explicar os dois.

## 9. F4: Painel do armazém

**Objetivo.** Uma única tela em que Sam, na segunda-feira de manhã, vê o estado do armazém e sabe o que fazer primeiro.

**SCO usado:** Cubo Analítico e KPIs de Negócio (IRIS BI), mostrados na página Sleigh Board. Até 10/12/2026 o painel era também um dashboard do IRIS BI (Painel de Controle); ver a decisão do autor de 10/12/2026 na Etapa 6.

**Nome do produto: Sleigh Board** (o "painel do trenó"), com o subtítulo "Holiday supply chain command center" sempre visível no topo do painel. Repositório sugerido: `crunchco-sleigh-board`. O concurso pede um painel, então o produto tem **uma única tela** com **8 widgets**, sem telas de detalhe (ampliado para 12 pela F5.8, com a aprovação do autor em 08/12/2026: "a ideia inicial eram 8 mas pode aumentar"). Desde 10/12/2026 a tela única é a página Sleigh Board: os widgets abaixo são blocos dela, distribuídos nas abas Today, Suppliers, Stock, Humidity e Sales.

**Layout (de cima para baixo, o mais urgente primeiro)**

| # | Widget (título na tela) | O que mostra | Origem |
| --- | --- | --- | --- |
| 1 | Frost Watch | Faixa de alerta de umidade: valor atual, limite de 70% e estado | F3 |
| 2 | Near-expiry stock | % do estoque com validade em até 21 dias, com a quantidade perto do vencimento e o total | KPI `NearExpiryStockPct` |
| 3 | Sales orders on time | % de pedidos de venda em dia sobre o total vencido até a data de referência, com as contagens: atrasados, em dia e total | KPI `SalesOrdersOnTimePct` (medidas `LateSalesOrders` e `OnTimeSalesOrders`) |
| 4 | Supplier on-time rate | Pontualidade geral de fornecedores, com meta de 90%, entregas no prazo e total | KPI `OnTimeDelivery` |
| 5 | Pack first | Item, lote, validade e quantidade do próximo lote a embalar | F2 |
| 6 | Naughty or Nice | 5 piores fornecedores: pontualidade e atraso médio | F1 |
| 7 | Fresh by Christmas | Estoque por faixa de validade: vencido, até 21 dias, 22 a 45 dias, mais de 45 dias | Cubo de estoque |
| 8 | Revenue by product | Receita total por produto, em barras | Cubo de vendas |

**Requisitos**

| ID | Requisito | Critério de aceite |
| --- | --- | --- |
| F4.1 | Cubo de estoque com dimensões produto, lote, localização e faixa de validade | MDX por faixa de validade funciona |
| F4.2 | KPI `NearExpiryStockPct`: valor em estoque com validade dentro da janela, dividido pelo valor total (ou por quantidade, se não houver custo; decidir na Fase 0), exibido também com a contagem e o total | Confere com SQL de referência |
| F4.3 | KPI `SalesOrdersOnTimePct` = pedidos de venda em dia / total de pedidos vencidos até a data de referência. **Em dia:** enviado até a data prometida. **Atrasado:** enviado depois da data prometida, ou não enviado com a data prometida já passada. Pedidos em aberto com data prometida futura ficam fora do total e aparecem à parte. Medidas `LateSalesOrders` e `OnTimeSalesOrders` exibidas junto, com meta configurável (padrão 95%). Definição final ajustada aos campos reais do SCO na Fase 0 | Confere com SQL de referência; atrasados + em dia = total; casos de borda testados (envio parcial, sem data prometida) |
| F4.4 | Widget de receita total por produto (cubo de vendas) | Soma igual ao total geral |
| F4.5 | Página Sleigh Board publicada automaticamente na instalação e com URL documentada no README (até 10/12/2026: dashboard do IRIS BI) | Abre após `docker compose up`, sem passos manuais |
| F4.6 | Todo título, rótulo e legenda em inglês, com título temático e descrição clara (ver Identidade visual) | Revisão manual |
| F4.7 | Cada KPI tem meta e cor (verde, âmbar, vermelho) com limites configuráveis, e o estado aparece também como texto | Limites documentados; estado legível sem cor |
| F4.8 | Tela única com os 8 widgets da tabela de layout (12 com a F5.8). Desde 10/12/2026: a página Sleigh Board, sem segunda tela nem dashboard do IRIS BI, com os 12 blocos nas abas Today, Suppliers, Stock, Humidity e Sales, nessa ordem | Teste: os 12 blocos estão na página, as abas na ordem, nenhum dashboard do IRIS BI instalado |
| F4.9 | Paleta da Identidade visual aplicada à página, nos temas claro e escuro | Teste das cores dos dois temas; revisão visual; paletas conferidas com o validador de daltonismo |
| F4.10 | **Opcional, só depois de todo o restante da Etapa 5:** modo escuro com botão para alternar. Caminho 1: tema nativo do IRIS BI, se a Fase 0 mostrar que existe. Caminho 2: página HTML simples servida pelo IRIS que embute o dashboard e troca o tema por CSS (sem React). Caminho 3: segundo dashboard escuro com link "Switch to dark mode". Paleta escura sugerida: fundo `#0F1F18`, cartões `#16291F`, texto `#F2EFE6`, com estados mais claros e a mesma regra de acessibilidade. Não usar React nem outro framework de frontend | Botão alterna sem perder dados nem estado; se nenhum caminho for viável, registrar no README e não entregar. **Entregue em 10/12/2026** na página Sleigh Board (caminho 2, sem dashboard embutido) |

**Regra de design:** no máximo 8 widgets (12 com a F5.8); se um número não muda uma decisão de Sam, não entra.

### Identidade visual (tema Natal)

| Uso | Cor |
| --- | --- |
| Fundo | neve `#FAFAF7`, cartões brancos |
| Cabeçalho e títulos | verde pinheiro `#14452F` |
| Destaque | vermelho natalino `#B3202A` |
| Detalhes e bordas | dourado `#C9A227` |
| Umidade e informação | azul gelo `#DCE9F2`, texto `#2F6FA8` |
| Texto | `#1F2A24` |
| Estado bom | verde `#2E7D4F` |
| Estado atenção | âmbar `#E0A100` |
| Estado crítico | vermelho `#C0262D` |

**Acessibilidade:** a cor nunca fica sozinha. Todo estado leva o rótulo OK, ATENÇÃO ou CRÍTICO, por causa do daltonismo (verde e vermelho). A umidade é informação, não erro, e fica em azul até passar do limite.

**Regras de nomes**

1. O que Sam vê (títulos de widget, subtítulo, README) usa o tema natalino, sempre com uma descrição clara ao lado.
2. O código não tem tema: identificadores em inglês técnico (`OnTimeDelivery`, `NearExpiryStockPct`, `SalesOrdersOnTimePct`, `WarehouseHumidity`).
3. **Pendência para a Fase 0:** confirmar quanto o IRIS BI permite personalizar cores, fundo, títulos de widget e tema escuro; se algo da paleta não for possível, registrar a limitação no README e usar a alternativa mais próxima.

## 9b. F5: Decisões de segunda-feira (adição aprovada em 08/12/2026)

**Objetivo.** Transformar os números do painel em ações: o que falta para montar as cestas da semana, para quem ligar, o que repor, o que vai estragar e, no topo, a lista do dia. Usa dados do dataset que F1 a F4 não usam: receita das cestas (`BOM`), plano de demanda (`DemandPlan`) e limites de estoque (`InventoryThreshold`). O armazém só guarda ingredientes (`PART001` a `PART016`); as cestas (`PROD001` a `PROD008`) são montadas pela receita.

| ID | Requisito | Critério de aceite |
| --- | --- | --- |
| F5.1 | O instalador carrega `BOM.csv` com o loader do próprio SCO (`DataLoader.LoadBOM`), que o `LoadData` não chama (BUG-3) | `SC_Data.BOM` com 39 linhas; idempotente |
| F5.2 | Faltas da semana: por ingrediente, necessidade das cestas a enviar no horizonte, disponível, chegando e falta; pedidos e cestas em risco e a peça que bloqueia **[Q20 a Q22]** | Necessidade e disponível conferem com SQL de referência; pedidos ok + em risco = pedidos no horizonte; alocação testada com casos pequenos |
| F5.3 | Lista de ligações: fornecedores com linhas de compra atrasadas, unidades faltando, dias de atraso e se travam cestas **[Q25]** | Confere com SQL de referência; ordem: trava cestas, depois unidades |
| F5.4 | Reposição: ingredientes abaixo do mínimo do SCO, com quantidade sugerida **[Q24]** | Confere com SQL de referência |
| F5.5 | "Usar ou perder": lotes elegíveis que a demanda prevista não consome antes do limite de envio **[Q23]** | Simulação testada com casos pequenos; total coerente com o estoque |
| F5.6 | Lista do dia (Sam's Monday to-do): até 7 ações em ordem (umidade crítica, faltas, ligações, usar ou perder, reposição), no máximo 2 de cada tipo (1 de reposição) para um tipo não ocupar a lista toda; cada uma com o motivo em números; "Nothing urgent" quando não há nada | Ordem, limites e conteúdo testados; texto sempre com números |
| F5.7 | API `GET /crunchco/api/v1/monday`: a lista do dia e o resumo das faltas em JSON, documentada no `/docs` | Testes HTTP |
| F5.8 | Painel: novos widgets "Sam's Monday to-do" (primeiro), "Will the baskets ship?", "Call list" e "Use it or lose it", com títulos temáticos e descrição. Desde 10/12/2026, blocos da página Sleigh Board; os KPIs do IRIS BI continuam | Ordem conferida em teste; total de widgets atualizado |

## 10. Plano de implementação

O trabalho tem **8 etapas** (Etapa N = Fase N em todo o documento), numeradas de 0 a 7. O autor pede ao Claude Code **uma etapa por vez**. Cada etapa tem janela, tarefas em lista, bônus que ela entrega e um critério de saída. O Claude Code não começa a etapa seguinte antes de os testes e o critério de saída da anterior passarem, e ao fim de cada etapa faz um commit e relata o que passou e o que ficou em aberto.

| Etapa | Entrega | Bônus que ela entrega | Janela |
| --- | --- | --- | --- |
| 0 | Descoberta do dataset e do SCO | Bug no SCO (oportunista) | 07 a 08/12 |
| 1 | Esqueleto, Docker, IPM e instalação | Docker (2), IPM (2, parte 1) | 08 a 10/12 |
| 2 | Dataset próprio e F1 (KPI de fornecedor) | Dataset próprio (3), Python embarcado (3) | 10 a 12/12 |
| 3 | F2 (API do próximo lote) e documentação interativa | Ideia da Comunidade (4) | 12 a 14/12 |
| 4 | F3 (alerta de umidade) | — | 14 a 16/12 |
| 5 | F4 (painel Sleigh Board) | — | 16 a 18/12 |
| 6 | Polimento, publicação e congelamento do código | IPM (parte 2), demo online (2, opcional), BI (3, decidido em 10/12) | 18 a 20/12 |
| 7 | Sem código: vídeo, artigos, pesquisa e provas no README | Vídeo (3), artigos (2 + 1), pesquisa (1) | 21 a 27/12 |

**Folga:** o código congela em 20/12 às 23h59 (leste dos EUA, ou seja, 01h59 de 21/12 em São Paulo). Planejar terminar o código em 19/12 e usar o último dia só para correções.

**Se faltar tempo, cortar nesta ordem:** (1) widgets extras do painel, (2) modo "live" da Open-Meteo (manter só o offline), (3) OpenAPI formal. Nunca cortar: testes, README e instalação com um comando.

### Etapa 0: Descoberta

**Janela:** 07 a 08/12. **Pedido ao Claude Code:** "Leia o SDD inteiro e execute somente a Etapa 0. Pare no fim e espere minha aprovação."

- [x] Subir a imagem do SCO e instalar o app `sc-developer-contest-setup`
- [x] Documentar em `docs/DATA_DISCOVERY.md` as tabelas relevantes (colunas, tipos, chaves, contagem de linhas)
- [x] Identificar data prometida e data real de entrega, lote e validade, status de pedidos e a localização do armazém
- [x] Verificar o que o SCO já oferece: cubos, KPIs, dashboard de exemplo, API REST e criação de problemas por código
- [x] Confirmar a data de referência do dataset e dados inconsistentes
- [x] Confirmar se a imagem traz Embedded Python e IPM
- [x] Ver quanto o IRIS BI permite personalizar cores, fundo e títulos de widget
- [x] Ler `GREST_intro`, `GREST_discover_doc` e `%iKnow.REST.Utils` e registrar o que reaproveitar na documentação interativa
- [x] Conferir a licença do Swagger UI
- [x] Decidir o namespace (próprio ou do SCO) e registrar o motivo
- [x] Criar `docs/SCO_BUGS.md` e anotar qualquer bug do SCO com passos para reproduzir
- [x] Atualizar este SDD com os nomes reais e listar as divergências

**Critério de saída:** `docs/DATA_DISCOVERY.md` completo e aprovado pelo autor.

### Etapa 1: Esqueleto, Docker, IPM e instalação

**Janela:** 08 a 10/12. **Bônus:** Docker (2), IPM (2, primeira parte). **Pedido:** "Execute somente a Etapa 1."

- [x] Criar a estrutura do repositório (seção 5), `LICENSE` open source e `.gitignore`
- [x] `module.xml` com o nome do pacote IPM e o comando de instalação
- [x] `Dockerfile` e `docker-compose.yml` a partir da imagem exata do SCO
- [x] Classe `Config` (data de referência, janela de 21 dias, limite de umidade, meta de pontualidade, modo da fonte de umidade)
- [x] `Installer` idempotente
- [x] Script único de testes (`%UnitTest`) e um teste de instalação
- [x] Esqueleto do README em inglês, com TL;DR e a Tabela de Bônus vazia (modelo da seção 13)

**Critério de saída:** `docker compose up` sobe o SCO com o app instalado; o pacote instala via IPM em ambiente local; os testes rodam.

### Etapa 2: Dataset próprio e F1 (KPI de fornecedor)

**Janela:** 10 a 12/12. **Bônus:** dataset próprio (3), Python embarcado (3). **Pedido:** "Execute somente a Etapa 2."

- [x] Criar `data/own_dataset/` com os cenários da seção 13 e `data/own_dataset/README.md`
- [x] Carregar o dataset pelo `Installer`
- [x] F1.1 a F1.5 (seção 6): cubo, medidas, KPI `OnTimeDelivery`, piores 5 fornecedores, "sem dados"
- [x] Método em Embedded Python para atraso médio e percentil 90 por fornecedor, chamado pelo serviço do F1
- [x] Testes de cada critério, com SQL de referência
- [x] Atualizar a Tabela de Bônus do README (dataset e Python)

**Critério de saída:** F1.1 a F1.5 passam em teste, o dataset carrega na instalação e o método Python bate com o SQL de referência.

### Etapa 3: F2 (API do próximo lote) e documentação interativa

**Janela:** 12 a 14/12. **Bônus:** ideia da Comunidade (4). **Pedido:** "Execute somente a Etapa 3."

- [x] F2.1 a F2.6 (seção 7): regra FEFO, janela de 21 dias, erros padronizados
- [x] Classe base `CrunchCo.REST.DocsBase`, `/openapi.json` e `/docs` com Swagger UI local (I1 a I5)
- [x] F2 herdando a classe base; segundo dispatch class de exemplo com `/docs` só por herança
- [x] `docs/openapi.yaml` gerado ou conferido pela classe base
- [x] Exemplos `curl` e a seção "How this differs from what IRIS already provides" no README (I6)
- [x] Reconferir no portal o status da ideia DPI-I-767 (I7)
- [x] Atualizar a Tabela de Bônus do README (ideia)

**Critério de saída:** F2.1 a F2.6 passam, `/docs` abre sem internet e o Try it out retorna o próximo lote.

**Notas da Etapa 3 (07/12/2026)**

- Aplicações web `/crunchco/api/v1` (F2) e `/crunchco/api/example` (I4), criadas pelo `Installer`. Login por senha do IRIS (padrão); o acesso não autenticado fica ligado só para a documentação abrir no navegador: `/docs` e `/openapi.json` não têm dados, e as rotas da API respondem 401 com desafio Basic sem login. A aplicação concede o papel do banco do namespace (`%DB_SC`); o F2 usa SQL embutido com variáveis (parametrizado), sem precisar de privilégios SQL.
- Lote sem validade (`expirationDate` vazio) é tratado como vencido; o dataset não tem nenhum (conferido).
- O F2 compara validades por dia (Q2/Q8): no empate de dia, a hora não desempata (cenário `PART004`: lote B antes de C).
- Swagger UI 5.36.0 fixado; arquivos guardados no banco pelo instalador, então `/docs` funciona sem internet e sem a pasta do módulo.
- `docs/openapi.yaml` é gerado pela classe base (`scripts/export-openapi.sh`) e um teste confere que está atualizado.
- DPI-I-767 reconferida em 07/12/2026: sem mudança (Oportunidade da Comunidade, 6 votos, sem implementação publicada).

### Etapa 4: F3 (alerta de umidade)

**Janela:** 14 a 16/12. **Pedido:** "Execute somente a Etapa 4."

- [x] Produção de Interoperability: serviço periódico, operação HTTP para a Open-Meteo e processo de comparação com o limite
- [x] Tabela `HumidityReading` e arquivo `data/humidity_fixture.csv` para o modo offline
- [x] F3.1 a F3.6 (seção 8): alerta único por episódio, histerese, falha da API sem derrubar a produção, produtos sensíveis no problema
- [x] KPI `WarehouseHumidity`
- [x] Testes com série sintética e resposta de erro simulada

**Critério de saída:** F3.1 a F3.6 passam e `docker compose up` funciona sem internet, com o alerta aparecendo no modo offline.

**Notas da Etapa 4 (07/12/2026)**

- Hosts `CrunchCo Humidity Poll` (BS), `CrunchCo Humidity Alert` (BP em código) e `CrunchCo Open-Meteo` (BO HTTP) adicionados à `SCDefaultProduction` e salvos na classe da produção (sobrevivem ao reinício). A regra fica em `CrunchCo.Humidity.Monitor`, testável sem a produção.
- "Atual" = última leitura observada; previsão = leituras previstas nas 48 h seguintes. Nenhuma regra usa o relógio; o relógio só marca o intervalo de consulta.
- Fixture offline `data/humidity_fixture.csv`: 74% observado em 11/12/2026 08:00 e pico previsto de 83% às 16:00. O instalador faz a primeira consulta offline, então o alerta já aparece após o `docker compose up`. Conferido com o container sem rede (`--network none`).
- Problema do SCO: `triggerType` `externalEvent`, `impactedObjectType` `Location`, `issueCategory` `Humidity`, `severity` 2 (escala não documentada no SCO: suposição). Fechamento por `UpdateIssue` com `noLongerValid`.
- Consultas da mesma localização são serializadas (lock), para a primeira consulta do instalador não colidir com a da produção.
- Adicionar hosts à produção em execução encerra a transação aberta pelo IPM; o instalador restaura o nível da transação.
- Modo live conferido uma vez contra a Open-Meteo real (HTTPS, configuração SSL `CrunchCo Open-Meteo`).
- Correção (10/12/2026): cerca de um minuto depois de subir, o IRIS confere os certificados de todas as configurações SSL e gera um alerta grave (severidade 3) para um certificado expirado. A configuração `CrunchCo Open-Meteo` usava o pacote do sistema (`/etc/ssl/certs/ca-certificates.crt`), e nele há uma raiz que expirou em 27/11/2026 (Entrust Root Certification Authority). O estado do IRIS ia para "alert", o `/irisHealth.sh` falhava e o container ficava "unhealthy" por vários minutos a cada início (o app seguia funcionando). Agora o instalador grava em `<mgr>/crunchco-sleigh-board/ca-certificates.pem` só os certificados do sistema válidos por mais um ano (`CADAYS`) e aponta a configuração para esse arquivo; a verificação do servidor continua ligada, e uma instalação antiga que ainda use o pacote do sistema é migrada. Teste `CrunchCo.Test.F3:TestTLSCertificatesValid`; HTTPS real para a Open-Meteo conferido com o novo arquivo (HTTP 200, 49 leituras). A data do certificado usa o relógio de propósito, porque o IRIS confere pelo relógio, não pela data de referência.

### Etapa 5: F4 (painel Sleigh Board)

**Janela:** 16 a 18/12. **Pedido:** "Execute somente a Etapa 5."

- [x] Cubo de estoque e KPIs `NearExpiryStockPct` e `SalesOrdersOnTimePct` (com `LateSalesOrders` e `OnTimeSalesOrders`)
- [x] Dashboard único com os 8 widgets na ordem da seção 9, publicado automaticamente na instalação
- [x] Paleta e nomes temáticos (identidade visual da seção 9), com estado sempre em texto além da cor
- [x] F4.1 a F4.9 com testes e SQL de referência
- [x] Registrar no README as limitações de personalização do IRIS BI, se houver
- [x] **Opcional, só se tudo acima estiver pronto:** modo escuro (F4.10), entregue em 10/12/2026 (Etapa 6)

**Critério de saída:** F4.1 a F4.9 passam e o painel abre após `docker compose up`, sem passos manuais.

**Notas da Etapa 5 (07/12/2026)**

- Cubos próprios: `SleighInventory` (um fato por lote, faixa de validade calculada com a data de referência) e `SleighSalesOrders` (um fato por pedido, classificado por `CrunchCo.Dashboard.SalesOrders`). Receita usa o `SalesOrderLineCube` do SCO.
- Dados do concurso: estoque perto do vencimento 61.189 de 122.783 unidades (49,8%, CRÍTICO); pedidos em dia 2.006 de 3.172 (63,2%, CRÍTICO), 1.166 atrasados, 427 pendentes (16 deles vencem no próprio dia 11/12).
- "Pack first" lista, para os 5 produtos com vencimento mais próximo, o lote que a regra do F2 manda embalar.
- Dashboard em código (`CrunchCo.Dashboard.SleighBoard`, `%DeepSee.UserLibrary.Container`), importado ao compilar. Web app próprio `/csp/sleighboard` com IRIS BI ligado (o `/csp/sc` do SCO tem IRIS BI desligado), só login por senha.
- Os widgets rodam como o usuário logado; as métricas do F1 usam SQL dinâmico. O instalador cria o papel `CrunchCo_Dashboard` (uso do portal do IRIS BI e `SELECT` no esquema `SC_Data`), concedido pelo web app. Só leitura.
- Limitações do IRIS BI: a lâmpada do scorecard só tem duas cores, então ATENÇÃO aparece como vermelho claro (sem âmbar) e o estado sempre vem escrito; as cores das barras seguem o tema do IRIS BI; o cabeçalho mostra o nome da empresa, por isso o texto é "Sleigh Board | Holiday supply chain command center"; formatos numéricos do scorecard seguem o idioma do navegador, então os KPIs já arredondam os valores.
- Modo escuro (F4.10) não entregue nesta etapa.

### Etapa 6: Polimento, publicação e congelamento do código

**Janela:** 18 a 20/12 (terminar o código em 19/12 e usar o último dia só para correções). **Bônus:** IPM (segunda parte), demo online (opcional). **Pedido:** "Execute somente a Etapa 6."

- [x] README final em inglês: TL;DR, instalação passo a passo, como abrir o painel, a API e o alerta, decisões de design e testes
- [ ] Publicar o pacote IPM e documentar o comando de instalação e como conferir o resultado (pacote pronto e testado; documentação feita; a publicação no registro é do autor)
- [ ] Cadastrar o app no Open Exchange com o mesmo README do GitHub (autor)
- [x] Instalar do zero em máquina limpa, seguindo só o README
- [x] Rodar todos os testes e conferir o checklist de entrega da seção 11
- [ ] Opcional: demo online no Developer Cloud, com URL e credenciais no README
- [x] Reconferir a ideia DPI-I-767 e fechar a Tabela de Bônus com provas e `+`
- [x] Bônus de BI: relatório do Power BI sobre views SQL dos cubos, com testes (decisão de 10/12/2026)
- [ ] Congelar o código até 20/12 às 23h59 (horário do leste dos EUA)

**Critério de saída:** checklist da seção 11 completo e app aprovado para o concurso.

**Notas da Etapa 6 (07/12/2026)**

- Pacote IPM 1.0.0: `FileCopy` de `data/`, `web/` e `THIRD_PARTY_LICENSES.md` para `<mgr>/crunchco-sleigh-board/` antes do instalador. Conferido gerando o `.tgz` e instalando num container SCO limpo (imagem sem o app): instalação completa e 92 testes passando. Gerar o pacote para publicar a partir de um container recém-construído (num container de desenvolvimento, classes de teste compiladas entram no pacote).
- Instalação do zero conferida com `git clone` do repositório e `docker compose up -d --build`, seguindo só o README: 92 testes passando.
- Ideia DPI-I-767 reconferida em 07/12/2026: continua "Community Opportunity".
- Ficam com o autor: criar o repositório público e enviar o código, publicar o pacote no registro IPM, cadastrar no Open Exchange, link do perfil da Developer Community no README e o congelamento até 20/12.

### Etapa 6b: F5 (decisões de segunda-feira)

**Pedido (08/12/2026):** "pode implementar tudo o que você acha importante e que pode me ajudar a vencer o concurso, a ideia inicial eram 8 mas pode aumentar."

- [x] F5.1 a F5.8 com testes e SQL de referência (29 testes em `CrunchCo.Test.F5`; suíte com 121 métodos)
- [x] Painel com os novos widgets (12 no total, grade de 20 linhas: o IRIS BI não rola a grade); README atualizado
- [x] Rebuild limpo e rodada de testes

**Notas da Etapa 6b (08/12/2026)**

- O `LoadBOM` do SCO também falha com o arquivo do concurso (nome em minúsculas, cabeçalho sem espaços, `NO`/`YES` em campo booleano) e devolve OK mesmo sem carregar nada: BUG-3 ampliado em `docs/SCO_BUGS.md`. O instalador carrega uma cópia normalizada com o próprio `LoadBOM` e confere as 39 linhas.
- Números na referência 2026-12-11: 181 pedidos no horizonte (274 cestas): 130 prontos, 51 esperando remessas atrasadas de Candy Canes (só 70 unidades elegíveis em estoque), 0 em risco. Seis fornecedores com 48 remessas de ETA vencida (até 7 dias). 35 lotes que o plano de demanda não consome a tempo (ex.: 2.774 Milk Chocolate Truffles com último dia de envio hoje). Quatro peças abaixo do mínimo do SCO, todas cobertas pelo que está a caminho.
- Nova configuração: `ShortageHorizonDays` (7) e `MondayActionLimit` (7).

**Ajustes pós-anúncio (08/12/2026), versão 1.1.0.** Revisão do anúncio do concurso e das respostas da organização nos comentários:

- Fonte de umidade externa ao IRIS (Irène: "it should be an external data source to IRIS. If you want to create a container that spoofs it, that's fine"): novo container `weather-mock` no `docker-compose.yml` (nginx com uma resposta gravada no formato da Open-Meteo, sem código) e modo `mock` (padrão no Docker, `HumidityMockUrl`). O modo `offline` continua para instalações IPM sem serviço de clima e para os testes; `live` continua para a Open-Meteo real.
- Business KPIs do SCO (tarefas 3 e 4): além de `OnTimeDelivery`, o instalador registra `NearExpiryStock`, `LateSalesOrders` e `HumidityAlertsOpen` (novo cubo `HumidityAlerts` sobre os episódios de alerta).
- README: plataformas (Windows, Linux, macOS; sem sudo se o usuário roda `docker`; sem bind mounts) e a troca de senha exigida no primeiro login pelos usuários padrão da imagem.
- Versão 1.1.0 com tag no git, para identificar a versão julgada no congelamento do código.
- ~~Em aberto, decisão do autor: o pedido da organização para baixar o dataset dos artefatos oficiais em vez de guardá-lo no repositório.~~ Resolvido em 10/12/2026: o autor aceitou o pedido (ver a nota de 10/12 no fim da Etapa 6b).

**Demo online e painel (09/12/2026).** A demo online no servidor do autor (ARM64, 1 núcleo, 6 GB) revelou quatro problemas, corrigidos com testes:

- Instalação travava em máquina lenta: o IPM ativa o módulo dentro de uma transação, e dentro de uma transação a liberação de um lock só acontece no fim dela. As construções de cubo seguravam os locks do IRIS BI, a sincronização de cubos do próprio SCO esperava por eles e a nossa construção seguinte esperava pela do SCO (deadlock). O instalador agora confirma a transação do chamador antes de instalar e devolve o nível de transação no fim; a espera por lock de cubo subiu para até 10 minutos e mostra quem segura o lock.
- A imagem ARM64 do SCO não declara healthcheck: o `docker-compose.yml` passa a declarar o `/irisHealth.sh`.
- O cubo de pedidos de venda (`SleighSalesOrders`) fazia uma consulta SQL por pedido para achar a data do último embarque (3.620 consultas, executadas em paralelo pelo IRIS). A reconstrução levava minutos e, enquanto isso, toda consulta ao cubo falhava com "Cube is locked for rebuilding". Agora todas as datas vêm de uma única consulta agrupada no início do build (`%OnBuildCube`), e o build caiu para menos de 1 segundo. Teste: `F4.TestSalesCubeBuildsQuickly`.
- Com 12 widgets numa grade de 20 linhas, numa janela de notebook alguns widgets mostravam só o cabeçalho, e os widgets padrão (scorecards com lâmpada de duas cores) ficavam pouco legíveis.

Decisão do autor (09/12/2026): o painel volta a ser **um só** (F4.8: tela única, 12 widgets), no IRIS BI e mais bonito. A divisão em dois painéis e a página HTML separada foram desfeitas. O to-do, os indicadores e as listas passam a ser **portlets** do IRIS BI (`CrunchCo.Dashboard.CardPortlet`, o ponto de extensão do IRIS BI para widgets próprios), que desenham o KPI do widget como um cartão legível (`CrunchCo.Dashboard.Card`): valor grande, estado escrito e cor (verde, âmbar, vermelho). Os dois gráficos também viram cartões de barras (os gráficos nativos escondiam os rótulos das barras em widgets baixos, como numa janela com zoom), com as faixas de validade em vermelho, âmbar, dourado e verde. Cada linha das listas cabe em uma linha (nome completo e lote no tooltip), e o tamanho do texto acompanha a altura da janela. Depois, um acabamento: os ids de sistema (lote, issue do SCO) saem do texto visível e ficam só no tooltip, o to-do mostra o motivo em até duas linhas, as duas taxas de pontualidade ganham uma barra com a marca da meta e os nomes da receita ganham mais largura. Por fim, inspirado no visual claro de um concorrente (app web próprio, fora do IRIS BI), o painel continua no IRIS BI mas muda de estilo: o link abre o visualizador embutido (`EMBED=1`, sem o cabeçalho do portal, só leitura), as barras de título e os cartões ficam brancos sobre fundo cinza claro (`#F3F5F4`), os números usam fonte monoespaçada, o to-do abre com a primeira ação em destaque ("Do first") e a data de referência, e o Fresh by Christmas vira uma barra empilhada com unidades e porcentagens. Isso substitui o verde pinheiro dos títulos da tabela de identidade visual; as cores de estado e o rótulo escrito continuam. Grade 12 x 12: to-do à esquerda, os cinco indicadores à direita, depois as listas e os gráficos. O IRIS gera os arquivos de navegador do portlet na pasta da aplicação web padrão do namespace (`/csp/sc`), então a aplicação `/csp/sleighboard` serve essa pasta, onde também fica o `index.html` (link curto para o painel). O instalador apaga o painel "Sleigh Board Details" de instalações atualizadas. Modo escuro (F4.10, opcional) não entregue.

Decisão do autor (09/12/2026, mais tarde): o concurso não limita a tecnologia da tela, e os dois concorrentes analisados usam uma página web própria, com o IRIS BI como segunda tela. Para ficar mais bonita, a tela principal passa a ser a **página Sleigh Board** (`CrunchCo.Board.Home`): HTML, CSS e JavaScript puro numa página só, sem build, sem framework e sem nenhuma requisição externa, servida pelo próprio IRIS na aplicação `/csp/sleighboard` (o login do IRIS protege a página e os dados). Os dados vêm em um JSON (`CrunchCo.Board.Data`, montado por `CrunchCo.Board.Service`) a partir do mesmo código da API, do painel IRIS BI e dos Business KPIs do SCO, então os números são iguais nas três telas. Abas: Today (manchete do dia, cinco indicadores, ações em ordem com prioridade e referências, call list, pack first), Suppliers (pontualidade por fornecedor com a meta), Stock (validade do estoque, seletor de lote F2, pack first, use it or lose it), Humidity (estado, gráfico observado e previsão com a linha de alerta, estoque sensível) e Sales (cestas da semana, receita por cesta). O painel IRIS BI continua igual e abre pelo botão "IRIS BI dashboard" do cabeçalho; o link curto `index.html` abre a página. A regra 3 do CLAUDE.md foi ajustada.

Decisão do autor (10/12/2026): a organização do concurso confirmou que a tela pode ser um front end próprio. O dashboard do IRIS BI sai e fica **só a página Sleigh Board** (F4.8: tela única), com um botão de tema claro e escuro no cabeçalho (**F4.10 entregue**). O tema é definido antes de a página ser desenhada (a escolha salva no navegador, senão a preferência do sistema) e o botão só troca as variáveis de cor, sem recarregar os dados: a aba aberta e o lote escolhido continuam. Paleta escura a partir da sugestão da F4.10: fundo `#0F1F18`, cartões `#16291F`, texto `#F2EFE6`; estados verde `#3DB97A`, âmbar `#D9A53A` e vermelho `#F06A60`, com o rótulo escrito. As faixas de validade (vencido, até 21 dias, 21 a 45 dias, mais de 45 dias) foram conferidas com o validador de daltonismo nos dois temas (claro `#BF3C2D`, `#E77707`, `#CDB71E`, `#2A7C4C`; escuro `#F46B63`, `#AC5F1D`, `#BA9A0D`, `#30A576`). O gráfico de umidade usa as cores do tema e mostra o valor e a hora ao passar o mouse. Saem as classes `CrunchCo.Dashboard.SleighBoard`, `CrunchCo.Dashboard.CardPortlet` e `CrunchCo.Dashboard.Card` (as rotinas de leitura de KPI que a página usava foram para `CrunchCo.Board.Service`); o instalador apaga os dashboards antigos de instalações atualizadas, e a aplicação `/csp/sleighboard` deixa de servir páginas do IRIS BI (IRIS BI desligado nela). Os cubos e os KPIs do IRIS BI continuam: a página lê os números deles, e os Business KPIs do SCO não mudam.

Decisão do autor (10/12/2026, mais tarde): o bônus **Visualização de BI (3 pontos) passa a Sim**, com o Power BI Desktop que o autor já tem instalado; o pedido substitui o "Não" da seção 13. Do lado do produto, só IRIS: quatro views SQL somente leitura no schema `CrunchCo_BI` (`CrunchCo.BI.Stock`, `SalesOrders`, `SupplierDeliveries` e `Revenue`), instaladas com o pacote, dão nomes legíveis às tabelas de fato e de dimensão dos cubos `SleighInventory`, `SleighSalesOrders`, `SupplierDeliveries` e do `SalesOrderLineCube` do SCO, cujas colunas têm nomes gerados pelo IRIS BI (`Dx…`, `Mx…`). Os testes `CrunchCo.Test.BI`, escritos antes das views, conferem que elas têm linhas, só colunas legíveis e os números dos KPIs da página; se os nomes gerados mudarem, eles falham. O Power BI é um cliente fora do container, como o navegador: o relatório `bi/SleighBoard.pbix` (páginas de 1280 x 720 e 1280 x 896, tema `bi/SleighBoard-theme.json`, imagens em `bi/`) lê as views pelo conector ODBC com o driver `InterSystems IRIS ODBC35` (o Power BI Desktop 2.160 não lista um conector do InterSystems IRIS, só o do Health Insight) e usa os parâmetros `IrisServer` (`localhost`) e `IrisPort` (1990, a porta do Sleigh Board ao lado do setup do concurso; nas portas padrão, 1972). Os filtros da página limitam o estoque e as entregas ao armazém `LOC-WARE-001`, como a página Sleigh Board, e os números batem com ela (49,8%, 63,2%, 82,8% e US$ 361.968). O arquivo guarda os dados do último refresh, então abre sem IRIS e sem login. Para atualizar, o IRIS exige usuário e senha em toda conexão SQL; o Power BI guarda as credenciais na máquina, nunca no arquivo. A instalação com um comando não muda.

Complemento (10/12/2026): a regra oficial pede um relatório interativo que ajude Sam a decidir, com o exemplo de escolher um fornecedor, ver os envios atrasados e decidir quem cobrar. O relatório ganhou a página **Supplier follow-up**: lista de fornecedores (um por vez), indicadores (no prazo, entregas atrasadas, atraso médio, em risco), colunas *At risk by supplier* (clicar numa coluna filtra a página) e duas tabelas, o que está em risco (pedido, produtos, unidades, datas prometida e prevista, dias de atraso, o mais atrasado primeiro) e as entregas atrasadas. A lista filtra os indicadores e as tabelas, não as colunas, que seguem comparando todos os fornecedores. A view `CrunchCo_BI.SupplierDeliveries` ganhou as colunas `Shipment`, `PurchaseOrder`, `Products`, `Units`, `Promised`, `Arrived`, `Expected` e `OverdueDays` e passou a incluir, como o F1, o pedido aberto com data prometida vencida e sem envio, que conta como em risco. Só existe um no dataset próprio (`PO-T005-6`) e nenhum no armazém do concurso. `OverdueDays` usa a data de referência configurada, que o SQL lê como `CrunchCo.Config_ReferenceDate()`. Dois testes novos em `CrunchCo.Test.BI`, escritos antes, conferem por fornecedor, nos dois armazéns, os números do F1 (no prazo, atrasadas, em risco, atraso médio) e os detalhes de três casos do dataset próprio. Como 417 pedidos do concurso têm mais de um envio, as tabelas somam as unidades: envios do mesmo pedido com os mesmos produtos e datas viram uma linha (4 casos nas 286 entregas atrasadas, nenhum nas 23 em risco). O pedido sai da view como está no SCO, em minúsculas: `MIN` sobre texto devolvia o valor em maiúsculas (collation SQLUPPER), por isso a view usa `%EXACT`, e um teste confere o pedido de cada envio. Com a Golden Oven Bakery selecionada, a página mostra os números do F1: 63,7% no prazo, 106 entregas atrasadas, 2,8 dias de atraso médio e 5 em risco, de 1 a 5 dias de atraso. A primeira página passou a se chamar Overview, e os nomes dos seus dois filtros, que estavam trocados, foram corrigidos.

Decisão do autor (10/12/2026, dataset): atendido o pedido da organização (Irène) de **não guardar o dataset do concurso no repositório**, por causa do tamanho do pacote IPM. Os 17 CSV de `data/contest/` (4,5 MB) saem do git (o `.gitignore` os ignora); o instalador (`CrunchCo.Installer.DownloadDataset`) os baixa do repositório oficial `isc-chlangle/sc-developer-contest-setup`, fixado no commit `90f15b9`, e confere o SHA-256 de cada um (`DATASETFILES`), antes de carregar. Arquivo já presente e correto não é baixado de novo; um arquivo só é gravado depois de o hash bater, e falha de rede ou hash diferente param a instalação com `INSTALL_DATA_DOWNLOAD_FAILED` ou `INSTALL_DATA_HASH_MISMATCH`. Os arquivos que estavam no repositório eram idênticos aos oficiais (conferido arquivo a arquivo, também como o GitHub os serve). Custo aceito: o build Docker e a instalação IPM precisam de acesso ao GitHub (o build já baixava o IPM de lá). Quatro testes novos em `CrunchCo.Test.Install`, escritos antes: hashes dos arquivos instalados, hash diferente e arquivo ausente, nada a baixar quando tudo confere, e falha de download sem arquivo pela metade. O dataset próprio (37 KB) continua no repositório.

### Etapa 7: Sem código (votação)

**Janela:** 21 a 27/12. Não há mudança de código; só itens que não exigem alteração do aplicativo. Esta etapa é do autor, com o Claude Code apenas para rascunhos.

- [ ] Vídeo de até 5 minutos: "Sam na segunda-feira" (pergunta, o que ele vê no Sleigh Board, decisão)
- [ ] 1º artigo na Comunidade de Desenvolvedores (por exemplo, o KPI de fornecedor ou a escolha do próximo lote)
- [ ] 2º artigo: tradução do primeiro para o português
- [ ] Responder à pesquisa do concurso
- [ ] Adicionar links e `+` na Tabela de Bônus do README para vídeo, artigos e pesquisa

**Critério de saída:** todos os pedidos de bônus constam na Tabela de Bônus do README até 27/12 às 23h59 (horário do leste dos EUA).

## 11. Testes, README e entrega

**Testes (`%UnitTest`)**

- Um conjunto por funcionalidade (`Test.F1`, `Test.F2`, `Test.F3`, `Test.F4`), mais um teste de instalação.
- Dados de teste determinísticos e pequenos, com a data de referência fixa; os resultados esperados vêm de SQL de referência escrito à parte.
- Todos os critérios de aceite das seções 6 a 9 viram pelo menos um teste.
- Um script único (`make test` ou equivalente) roda tudo dentro do container e falha com código diferente de zero.

**README (inglês, na raiz do repositório e idêntico na página do Open Exchange)**

1. **TL;DR** no topo: o que é, para quem, como subir em um comando.
2. O problema de Sam e a solução, por tarefa.
3. Pré-requisitos e instalação passo a passo (Docker Compose e, alternativamente, IPM).
4. Como abrir o painel, chamar a API (exemplos `curl`) e ver o alerta de umidade.
5. Demonstração: vídeo (link) e/ou descrição com capturas de tela.
6. Decisões de design e premissas dos dados.
7. Como rodar os testes.
8. Tabela de Bônus obrigatória, no modelo da seção 13.
9. Autor e link do perfil da Developer Community.

**Checklist de entrega**

- [ ] Repositório público no GitHub ou GitLab com licença open source
- [x] Instalação testada do zero em máquina limpa, seguindo só o README
- [x] Usa a imagem exata do SCO exigida
- [ ] README idêntico no repositório e no Open Exchange, com TL;DR
- [x] Vídeo ou descrição de funcionamento (descrição no README; vídeo na Etapa 7)
- [ ] App cadastrado no Open Exchange (nova submissão) e aprovado pela organização
- [ ] Código congelado até 20/12/2026 23h59 (leste dos EUA)
- [ ] Tabela de Bônus preenchida, se aplicável
- [ ] Artigo ou vídeo extra publicado na votação (21 a 27/12), se desejado

## 12. Regras de trabalho para o Claude Code

Instruções diretas ao agente que vai implementar. Copiar esta seção também para o `CLAUDE.md` do repositório.

1. **Leia este spec inteiro antes de agir** e comece pela Fase 0. Não escreva código de produto antes de `docs/DATA_DISCOVERY.md` existir e o autor aprovar.
2. **Nunca invente** nomes de tabelas, classes ou campos do SCO. Se não conseguir confirmar no ambiente, marque como suposição e pergunte.
3. **Tudo em inglês**: código, comentários, commits, mensagens, README. Apenas este spec é em português.
4. **Somente IRIS**: ObjectScript, SQL, IRIS BI, Interoperability, `%CSP.REST`, `%UnitTest`, IPM. Python apenas como Embedded Python no ponto definido na seção 13; sem Node ou outras linguagens no produto. Páginas web servidas pelo IRIS podem usar HTML, CSS e JavaScript puro (decisão de 09/12/2026): sem build, sem framework, sem biblioteca ou requisição externa.
5. **Uma fase por vez.** Ao fim de cada fase: rode os testes, atualize o README, faça um commit com mensagem clara e relate o que passou e o que ficou em aberto.
6. **Teste primeiro** sempre que possível: escreva o teste do critério de aceite (F1.x a F4.x) e depois a implementação.
7. **Nada de "hoje" do sistema:** use a data de referência configurável em toda regra de negócio.
8. **SQL parametrizado**, sem concatenar entrada do usuário; tratar erros com códigos e mensagens consistentes.
9. **Não altere dados mestres do SCO**; apenas leia, exceto para criar problemas (F3).
10. **Mantenha o escopo.** Se surgir uma ideia fora das seções 6 a 9, anote em `docs/IDEAS.md` e não implemente.
11. **Reprodutibilidade:** o resultado final deve subir com um único `docker compose up`, sem passos manuais, e ser validado em um ambiente limpo.
12. **Quando houver ambiguidade ou conflito** entre este spec e o dataset real, pare e pergunte ao autor em vez de decidir sozinho.

**Definition of Done do projeto:** todas as linhas de aceite F1.x a F4.x passam em teste automatizado, o checklist da seção 11 está completo e uma pessoa de fora consegue instalar e usar o app seguindo só o README.

## 13. Bônus de tecnologia

Os bônus saíram em 04/12/2026: até 29 pontos em 12 categorias. Este spec mira cerca de 29 (26 até a decisão de 10/12/2026 de fazer o bônus de BI). Só vale o que estiver na **Tabela de Bônus do README**; pedido por Discord, e-mail, mensagem ou comentário não conta. Depois de 20/12 não há mais mudança de código (só correções críticas a critério dos organizadores, sem nova funcionalidade); vídeo, artigos e pesquisa podem ser adicionados até 27/12.

| Bônus | Pts | Decisão | O que entregar | Prazo |
| --- | --- | --- | --- | --- |
| Criar o próprio dataset | 3 | Sim | Conjunto extra de entregas e lotes com validades variadas e casos de borda, carregado como entrada do app pelo instalador, documentado contra o modelo de dados do SCO | Código, 20/12 |
| Docker | 2 | Sim | `docker-compose.yml` e comandos no README para rodar o app com o SCO e testar uma tarefa de dados | Código, 20/12 |
| Pacote IPM | 2 | Sim | Pacote publicado, comando de instalação no README e como conferir que funcionou | Código, 20/12 |
| Python embarcado | 3 | Sim | Um ponto único e real em Embedded Python (ver abaixo) | Código, 20/12 |
| Implementar uma Ideia da Comunidade | 4 | Sim: Automatically Expose Interactive API Documentation | Ideia marcada como Oportunidade da Comunidade no Portal de Ideias, com link no README e explicação de como ajuda Sam | Código, 20/12 |
| Achar bug no SCO | até 3 | Oportunista | Bug reproduzível com passos (2 pontos pelo 1º, 1 pelo 2º), registrado em `docs/SCO_BUGS.md` durante a Fase 0 | 20/12 |
| Demo online | 2 | Sim (10/12/2026: servidor do autor, http://163.176.71.47:52774/csp/sleighboard/index.html, usuário e senha `demo`, no README) | URL e credenciais de demonstração no README. Hospedagem no InterSystems Developer Cloud (20 créditos, pedido por e-mail a openexchange.team@intersystems.com com nome e link do app, usando o e-mail do Open Exchange) | 20/12, só com tempo sobrando |
| Vídeo (até 5 min) | 3 | Sim | Demo funcionando de "Sam na segunda-feira": a pergunta, o que ele vê no Sleigh Board, a decisão. Não vale vídeo promocional nem só slides | Até 27/12 |
| 1º artigo na Comunidade | 2 | Sim | Artigo sobre o SCO (ex.: o KPI de fornecedor ou a escolha do próximo lote) | Até 27/12 |
| 2º artigo | 1 | Sim | Tradução do 1º artigo para o português | Até 27/12 |
| Responder à pesquisa | 1 | Sim | Pesquisa do concurso sobre criar conteúdo com o SCO | Até 27/12 |
| Visualização de BI | 3 | Sim (decisão de 10/12/2026; antes era Não) | Só Power BI ou Tableau contam (a organização confirmou que Superset e Metabase não valem, e o BI nativo do IRIS também não conta). Relatório do Power BI Desktop (`bi/SleighBoard.pbix`, páginas Overview e Supplier follow-up) por ODBC sobre views SQL dos cubos (`CrunchCo_BI`); o cliente e o driver ODBC ficam fora do container. Ver a decisão de 10/12/2026 na Etapa 6 | Código, 20/12 |

**Python embarcado: onde e como.** O cálculo das estatísticas de atraso por fornecedor (atraso médio e percentil 90 em dias) é um método em Embedded Python (`Language = python`), chamado pelo serviço do F1. As regras de negócio críticas (F2, janela de 21 dias, alertas) seguem em ObjectScript. Resultado verificável contra o SQL de referência. Confirmar na Fase 0 que a imagem do SCO traz Embedded Python.

**Dataset próprio.** Arquivos em `data/own_dataset/`, carregados pelo `Installer`, com um README curto (`data/own_dataset/README.md`) dizendo quais objetos e campos do SCO preenchem e que cenários cobrem (lote vencido, lote com menos de 21 dias, fornecedor sempre atrasado, fornecedor pontual, entrega parcial). Os testes das seções 6 a 9 podem usar esse dataset.

**Ideia da Comunidade.** Escolhida: "Automatically Expose Interactive API Documentation" (Portal de Ideias, categoria Developer Experience, status Oportunidade da Comunidade). A ideia pede documentação interativa automática, como /docs, para dispatch classes baseados em %CSP.REST. Ajuda o Sam porque a equipe do armazém testa a API F2 no navegador, sem curl. Descartadas: carregar datasets do Kaggle (exige credenciais e rede, quebra a instalação sem passos manuais) e adaptador de WhatsApp (exige conta e API do WhatsApp Business, quebra a demo offline).

**Escopo da implementação da ideia**

| ID | Requisito | Critério de aceite |
| --- | --- | --- |
| I1 | Classe base reutilizável (proposta: `CrunchCo.REST.DocsBase`, estendendo `%CSP.REST`) que gera o JSON OpenAPI a partir do `UrlMap` do dispatch class e o serve em uma rota `/openapi.json` | Teste: o JSON é válido e lista todas as rotas da API F2 |
| I2 | Rota `/docs` com Swagger UI, com todos os arquivos dentro do repositório (sem CDN) | Abre sem internet |
| I3 | A API F2 herda da classe base, sem código extra de documentação por rota além do necessário | `/docs` mostra `GET /items/:id/next-batch` e o botão Try it out retorna o próximo lote |
| I4 | Outro dispatch class qualquer ganha `/docs` apenas herdando a classe base | Exemplo mínimo no README e teste |
| I5 | Licença dos arquivos do Swagger UI conferida e incluída no repositório (`THIRD_PARTY_LICENSES`) | Arquivo presente e citado no README |
| I6 | README com o link da ideia, o que foi implementado e como isso ajuda o Sam | Revisão manual |
| I7 | **Fase 0:** ideia confirmada em 07/12/2026 (DPI-I-767, Oportunidade da Comunidade desde 20/08/2025, 6 votos); reconferir status e implementações de outros membros até 20/12 e anotar o link | Link e status registrados em `docs/DATA_DISCOVERY.md` |

Se a ideia deixar de ser elegível na Fase 0, a segunda opção é o carregador de datasets do Kaggle, com um dataset de exemplo incluído no repositório para não depender de rede na instalação. A `docs/openapi.yaml` da seção 7 passa a ser gerada ou conferida por essa classe base.

**Ajustes após ler a página da ideia (DPI-I-767)**

- **Rotas relativas à aplicação:** `/docs` e `/openapi.json` ficam sob o mesmo caminho da API, por exemplo `/crunchco/api/v1/docs`, como no exemplo da ideia (`/myapp/patientapi/docs`).
- **Documentação sempre em dia:** o JSON é gerado a partir do `UrlMap` e das assinaturas dos métodos, com cache invalidado quando a classe é recompilada. Nunca um arquivo fixo.
- **Fase 0:** ler as seções `GREST_intro` e `GREST_discover_doc` da documentação do IRIS (indicadas por Benjamin De Boe, da InterSystems, nos comentários) e a classe `%iKnow.REST.Utils`, que gera uma definição Swagger mas é deprecated e interna: serve só de referência, sem dependência no código. Registrar em `docs/DATA_DISCOVERY.md` o que o IRIS já oferece e o que a classe base acrescenta.
- **README:** incluir uma seção "How this differs from what IRIS already provides", para os juízes entenderem o valor adicional.
- **Risco:** outro membro (Ashok Kumar Thangavel, autor da ideia) comentou que pensa em criar uma interface `/docs` parecida com a do FastAPI. Reconferir a ideia em 20/12.
- **Link para o README:** `https://ideas.intersystems.com/ideas/DPI-I-767` (conferir antes de publicar).

**Tabela de Bônus (modelo do README)**

| Bonus title | Proof | Added |
| --- | --- | --- |
| Create your own dataset |  |  |
| Business Intelligence visualization |  |  |
| Embedded Python |  |  |
| Docker container usage |  |  |
| IPM package deployment |  |  |
| Online demo |  |  |
| Implement an InterSystems Community Idea |  |  |
| Find a bug in Supply Chain Orchestrator |  |  |
| Complete the survey |  |  |
| First article on Developer Community |  |  |
| Second article on Developer Community |  |  |
| Video |  |  |

Para cada bônus pedido: link ou evidência na coluna Proof e um `+` na coluna Added. As linhas dos bônus não pedidos ficam em branco.
