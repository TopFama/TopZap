# TopZap — Construtor de Chatbots por Caixa de Entrada

Plano de implementação (rascunho para aprovação), 09/12/2026.

---

## 1. O que os dois workflows fazem hoje

Os dois fluxos são o mesmo bot, a **Laura**, rodando em dois canais.

| | CHATBOT LAURA (`VL52gdgolOn3jLdJ`) | CHATBOT LAURA – EVOLUTION (`VmnkjaG8CjYTwyJa`) |
|---|---|---|
| Canal | WhatsApp Cloud API (Meta), phone_number_id `315600264978811` | Evolution API, instância `LAURA - BOT`, webhook `/laura-evolution` |
| Status | inativo | ativo, mas restrito ao número de teste `5563981240208` |
| Como o menu aparece | menu nativo do WhatsApp (`interactive.list`, "Ver opções") e botão de link (`cta_url`) | texto com opções numeradas (`*1* - Falar com vendedor`) e "Digite o número da opção" |
| Como a resposta é lida | `list_reply.id` (o id da opção volta direto) | o número digitado é traduzido em id pelo mapa salvo no Redis `evolution:laura:opcoes:{user}` (48h), gravado pelo sub-workflow `w7cigwK9AIECSPfh` |
| Tempo de vida do menu | 30 min (TTL 1800s) | 5 min (TTL 300s) |

### Lógica de navegação (igual nos dois)

1. **Entrada**: só aceita mensagem recebida (não `from_me`). Cada `message_id` é processado uma vez só (Redis `incr`, 24h).
2. **Estado da conversa** fica no Redis `…:menu:{user}`. Ele guarda `{current_state, previous_state, context}`. Os estados são `menu_inicial`, `menu_estados_vendedor`, `menu_lojas_vendedor` (com `uf` e `page`) e o de aguardar CPF.
3. **Roteamento por id da opção** (`Navegar pelas listas`):
   - `menu:0`: início. `menu:1..9`: opções do menu principal.
   - `states`: lista de estados.
   - `stores:GO:0`: lojas do estado, com paginação.
   - `store:XX` e `social:instagram|facebook:XX`: ações da loja.
   - `link:pix|renegociacao|topcard|carreiras|app|seguro`: envia o botão de link.
   - Qualquer outra coisa é texto livre, interpretado pelo estado atual (CPF, código ou cidade da loja).
4. **Menu principal**:
   1. Falar com vendedor: estado, depois loja, depois contato e redes da loja.
   2. Pagar pelo Pix.
   3. TopFama Card.
   4. **Falar com atendimento** (transbordo).
   5. TopDelivery.
   6. Renegociação.
   7. Compra Segura.
   8. Trabalhe conosco.
   9. Baixar app.
   - 0: CPF, depois consulta das parcelas no SETA, depois opções Pix ou renegociar.
5. **Dados dinâmicos**:
   - Lojas vêm do Google Sheets (colunas `uf, loja, cidade, telefone, instagram, facebook`).
   - Parcelas vêm do Postgres do SETA (`financeiro_titulos` por `cpfcnpj`).
   - O CPF é validado (formato e dígitos verificadores).
6. **Mensagem não reconhecida**: mostra a ajuda e renova o menu. A ajuda é limitada a 1 aviso a cada 5 ou 10 minutos.
7. **Inatividade**:
   - Um cron roda a cada 1 minuto.
   - Após **30 min** sem resposta, envia a mensagem de encerramento (no Cloud API só dentro da janela de 24h) e limpa a sessão.
   - Usa "claim" e "snapshot" para não enviar duas vezes.
8. **Transbordo humano (opção 4)**: envia o cartão de contato do 0790 e, uma vez a cada 24h, chama o sub-workflow `HueP1bLwlO1LtiLJ`. Esse sub-workflow:
   - cria ou reaproveita o contato no Chatwoot;
   - vincula o contato à **inbox 95**;
   - abre a conversa `open`;
   - envia o template `saudacao_cliente`.

### Pontos fracos que a nova versão resolve

- **Tudo está fixo no código**: números, inbox 95, textos, links e UFs. Há 4 cópias de nós por UF. Nada é editável por quem não usa o n8n.
- **Cada canal é um workflow inteiro duplicado**. A diferença real entre os dois é só a forma de desenhar o menu.
- **O transbordo não avisa nenhum atendente**: só abre a conversa na inbox, sem atribuição nem notificação push.
- **Risco de segurança**: o `Buscar parcelas` do fluxo Cloud API monta o SQL concatenando o CPF digitado (risco de SQL injection). O fluxo Evolution já usa `$1`.
- **O estado vive no Redis do n8n**: o atendente não enxerga em que ponto do bot o cliente está.

---

## 2. Proposta: motor de fluxos nativo no TopZap

O fluxo é desenhado e editado dentro do TopZap e roda no próprio backend, usando as caixas de entrada que já existem. O n8n deixa de ser necessário para o bot. Ele continua opcional como "Ação externa (webhook)".

**Por que nativo, e não gerar workflows n8n pelo MCP:**
- o usuário leigo não precisa tocar no n8n;
- o estado e o histórico do bot ficam na conversa e o atendente vê tudo;
- o transbordo e o push usam os recursos nativos de atribuição e notificação;
- não há 2 workflows por canal: o mesmo fluxo serve qualquer caixa e só a renderização muda.

### 2.1 Modelo de dados (novas tabelas)

| Tabela | Campos principais |
|---|---|
| `chatbot_flows` | account_id, nome, descrição, status (`rascunho`/`publicado`/`pausado`), versão publicada |
| `chatbot_flow_versions` | flow_id, número, `graph` JSONB (nós e ligações), publicado_em, publicado_por |
| `chatbot_flow_inboxes` | flow_id, inbox_id (**a caixa que responde**), modo de resposta (`auto`/`menu_nativo`/`texto_numerado`), configurações de tempo, número de teste opcional |
| `chatbot_sessions` | conversation_id, contact_id, flow_version_id, nó atual, pilha de navegação (para o "voltar"), `variables` JSONB, last_activity_at, status (`ativa`/`transferida`/`encerrada`/`expirada`) |
| `chatbot_data_sources` | listas reutilizáveis: planilha Google, tabela interna, consulta SQL cadastrada pelo admin, HTTP |

**Configurações de tempo por caixa** (substituem os valores fixos de hoje):

| Configuração | Padrão |
|---|---|
| Expiração do menu | 5 ou 30 min |
| Inatividade até encerrar | 30 min |
| Texto da mensagem de encerramento | editável |
| Intervalo mínimo do aviso "não entendi" | 5 min |
| Atraso entre mensagens | 800 ms |
| Horário de funcionamento | — |
| Reenvio do transbordo | 24h |

### 2.2 Blocos do editor (linguagem simples para leigos)

| Bloco | Para que serve | Equivale hoje a |
|---|---|---|
| 💬 **Mensagem** | texto, imagem/arquivo, cartão de contato, botão de link | Lista TopCard, Pix, Contato 0790 |
| 📋 **Menu** | pergunta com opções; cada opção liga a um próximo bloco; "0 – Voltar" automático | Lista inicial, Lista após parcelas |
| ❓ **Pergunta** | pede um dado (texto, número, CPF, e-mail, data), valida e guarda em variável | Validar CPF |
| 🔀 **Condição** | segue caminhos diferentes conforme variável, horário ou resultado | CPF válido?, Loja encontrada? |
| 🗂️ **Lista dinâmica** | menu ou busca montados a partir de uma fonte de dados (com paginação e busca por código/nome) | Estados, Lojas por UF, Localizar loja |
| 🔎 **Consulta** | busca dados numa fonte cadastrada e formata a resposta | Buscar parcelas no SETA |
| 👤 **Transferir para atendimento** | caixa de entrada de destino, time ou agente, etiquetas, mensagem ao cliente, fora do horário → caminho alternativo | opção 4 "Falar com atendimento" |
| ↪️ **Ir para** / 🏁 **Encerrar** | pula para outro bloco / finaliza com mensagem | Limpar memória |

**Modo de resposta (renderização automática por canal):**

- **WhatsApp Cloud API**: o Menu vira `interactive` nativo.
  - Até 3 opções: *botões*.
  - De 4 a 10 opções: *lista* "Ver opções".
  - Acima de 10: lista paginada ("Ver mais").
  - O editor avisa os limites da Meta (título com até 24 caracteres, até 10 linhas por lista).
- **Evolution / API / outros canais**: o Menu vira texto numerado, igual ao sub-workflow atual. O número digitado é mapeado para a opção pela sessão, sem Redis à parte.
- O usuário pode forçar um modo por caixa de entrada.

### 2.3 Motor de execução (backend)

1. **Gatilho**: uma mensagem recebida numa caixa com fluxo publicado.
   - Se a conversa está "com o bot" (status `pending`), a mensagem vai para o `Chatbot::FlowRunner` (job em fila).
   - Se a conversa já está com um humano (`open`), o bot não responde.
2. **Idempotência**: cada `source_id` da mensagem é processado uma vez só (equivale a "Mensagem inédita?").
3. **Execução**:
   - lê a sessão;
   - resolve a resposta: id do menu nativo, número digitado ou texto livre;
   - executa os blocos até chegar num bloco que espera resposta;
   - salva o nó atual, a pilha e as variáveis.
4. **Envio**: usa o próprio serviço de envio da caixa (Cloud ou Evolution). As mensagens do bot aparecem na conversa marcadas como "🤖 Bot".
5. **Inatividade**: no lugar do cron por minuto, cada resposta do bot agenda um job para "agora + tempo de inatividade". O job confere `last_activity_at` antes de agir, como o snapshot de hoje, e respeita a janela de 24h da Meta.
6. **"Não entendi"**: reenvia o menu atual com limite de frequência configurável.
7. **Segurança**:
   - consultas SQL só a partir de consultas pré-cadastradas pelo admin, sempre parametrizadas (`$1`);
   - o usuário final só escolhe a consulta e mapeia a variável, nunca escreve SQL.

### 2.4 Transbordo humano e notificação push

Quando a sessão chega no bloco **Transferir para atendimento**:

1. O bot envia a mensagem ao cliente (editável): "Vou te transferir para um atendente…".
2. A conversa é encaminhada conforme a configuração do bloco:
   - **Mesma caixa (padrão)**: a conversa muda de `pending` para `open`, recebe o time/agente e as etiquetas, e ganha uma *nota interna* com o resumo do caminho no bot (ex.: "Menu › Falar com vendedor › TO › Loja 12", CPF informado etc.).
   - **Outra caixa de entrada** (como o 0790 hoje): abre a conversa na caixa de destino (com template se for Cloud API fora da janela), envia o cartão de contato se configurado e fecha a do bot.
3. A **atribuição** pode ser a um agente fixo, round-robin no time ou "menos ocupado". Se não houver agente online, a conversa fica na fila do time.
4. **Notificação push** do TopZap para o agente atribuído (ou todos do time):
   - novo tipo `chatbot_handoff`, "Novo atendimento transferido pelo bot: {cliente} – {motivo}";
   - entregue por web push (navegador), app mobile e e-mail, conforme as preferências do agente.
5. A sessão do bot fica `transferida`. Quando o atendente resolve a conversa, a próxima mensagem do cliente reinicia o bot.

### 2.5 Pontos de integração no código do TopZap (branch `topzap-v4.19.1`)

| Necessidade | Onde já existe | O que muda |
|---|---|---|
| Conversa começa "com o bot" | `Conversation#determine_conversation_status` → `set_active_bot_conversation` (status `pending`) quando `inbox.active_bot?` | `InboxBotStatus#active_bot?` passa a considerar um fluxo publicado vinculado à caixa; `conflicting_bot_provider` ganha `:chatbot_flow` (só um bot por caixa) |
| Receber a mensagem do cliente | `AgentBotListener#message_created` (eventos do dispatcher) | novo `ChatbotFlowListener#message_created` → `Chatbot::ProcessMessageJob` (Sidekiq) só para mensagem recebida em conversa `pending` |
| Menu nativo da API oficial | `Whatsapp::Providers::WhatsappCloudService#send_interactive_text_message` já converte `content_type: input_select` em `interactive` | o bloco Menu cria a mensagem `input_select`; para Evolution/API cria texto numerado |
| Transbordo | `Conversation#bot_handoff!` (pending → open, `waiting_since`, evento `conversation_bot_handoff`) | `Chatbot::HandoffService`: time/agente, etiquetas, nota interna, depois `bot_handoff!` |
| Relatórios do bot | `V2::Reports::BotMetricsBuilder` já conta `conversation_bot_handoff` | relatório de bot passa a valer para os fluxos sem código novo |
| Notificação | `NotificationListener#conversation_bot_handoff` avisa todos os membros da caixa como `conversation_creation` | novo tipo `chatbot_handoff` (push e e-mail, com preferência por agente) direcionado ao agente ou ao time escolhido no bloco |

---

## 3. UI/UX (pensada para usuário leigo)

**Configurações → Chatbots**

1. **Lista de chatbots**: cartões com nome, caixas de entrada vinculadas, status (Ativo/Rascunho/Pausado) e as métricas do dia (conversas, transferências, encerradas por inatividade).
2. **Assistente "Novo chatbot"** em 3 passos:
   1. Nome e modelo: *Em branco*, *Laura – WhatsApp oficial*, *Laura – Evolution*.
   2. **Qual caixa de entrada vai responder?** (seletor com o ícone do canal; o modo de resposta é sugerido automaticamente).
   3. Tempos, com valores prontos e explicação em linguagem simples ("Se o cliente não responder em **30 min**, encerrar e enviar: …").
3. **Editor visual**:
   - canvas com blocos e conexões (arrastar/soltar, zoom, minimapa);
   - paleta de blocos à esquerda;
   - **painel lateral de edição** à direita: formulários simples, sem código, com variáveis inseridas por botão (`{nome}`, `{cpf}`);
   - **pré-visualização em celular** ao lado: mostra o menu como ficará no WhatsApp (lista nativa ou texto numerado);
   - **botão "Testar"**: simulador de chat dentro do editor, sem enviar ao cliente real;
   - validação antes de publicar (opção sem destino, menu com mais de 10 itens no Cloud API, bloco solto);
   - rascunho e publicado com histórico de versões e "restaurar versão".
4. **Na conversa (Caixa de entrada)**:
   - etiqueta "🤖 Em atendimento pelo bot" / "Transferido pelo bot";
   - painel lateral com o caminho percorrido e as variáveis coletadas;
   - botão "Assumir conversa", que pausa o bot.

---

## 4. Fases de entrega

| Fase | Entrega | Critério de pronto |
|---|---|---|
| 0 | Confirmar repositório/stack do TopZap, subir no Docker local com Postgres/Redis | app rodando local com caixas de teste |
| 1 | Migrations, modelos e API REST (CRUD de flows, versões e vínculo com caixa) | testes de modelo e request verdes |
| 2 | Motor `FlowRunner`, renderizadores (Cloud nativo × texto numerado), idempotência, jobs de inatividade | fluxo Laura completo roda no simulador |
| 3 | Bloco Transferir, atribuição, nota interna, **push `chatbot_handoff`** | agente recebe push ao transferir |
| 4 | Editor visual, assistente, pré-visualização, simulador, versões | usuário cria fluxo sem código |
| 5 | **Importar os 2 workflows da Laura como modelos** (textos, menus, links, lojas via Sheets, parcelas SETA parametrizada, 30 min, transbordo para a caixa do 0790) | comportamento igual ao n8n no número de teste |
| 6 | Testes ponta a ponta no Docker local e **prints das telas** | prints enviados para validação |
| 7 | Rollout: Evolution no número de teste `5563981240208`, n8n em paralelo, depois troca da caixa | sem regressão por 1 semana; desliga o n8n |

---

## 5. Decisões em aberto

1. **Código do TopZap**: confirmado pelo inventário do `TopInfra`.
   - Repositório: `github.com/TopFama/TopZap`, um Chatwoot customizado.
   - Produção: imagem `chatwoot-custom:v4.19.1-topzap6` em `/opt/chatwoot` na `topfama-vps`.
   - A pasta local `ProjetosDEV/TopZap` está vazia. O `ProjetosDEV/chatwoot` é o Chatwoot original na versão 4.13, não serve de base.
   - **Fase 0 começa clonando o `TopFama/TopZap` nesta pasta.**
   - Ele já tem os conceitos de caixa de entrada, times, atribuição e notificações push.
2. **Motor nativo (recomendado)** ou **TopZap como editor que gera e publica workflows no n8n via API/MCP**. A segunda opção reaproveita o n8n, mas mantém a duplicação por canal e deixa o estado fora da conversa.
3. **Fontes de dados**: manter a lista de lojas no Google Sheets (conta de serviço) ou migrar para uma tabela editável dentro do TopZap (mais amigável para leigos).
