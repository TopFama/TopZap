// Ready-made flows offered when creating a chatbot. The two "Laura" templates reproduce the
// n8n workflows CHATBOT LAURA (WhatsApp API oficial) and CHATBOT LAURA - EVOLUTION API: the
// conversation is the same, only the way menus are shown and the menu timeout differ.

const SOCIAL = {
  instagram: 'https://www.instagram.com/lojastopfama/',
  facebook: 'https://www.facebook.com/lojastopfama',
};

const store = (estado, uf, loja, cidade, telefone) => ({
  estado,
  uf,
  loja,
  cidade,
  telefone,
  ...SOCIAL,
});

// Same query the n8n flow runs on the SETA database; {{cpf}} is sent as a bind parameter.
const PARCELAS_SQL = `select ft.vencimento, ft.valor, ft.documento
  from financeiro_titulos ft
 inner join pessoas p on p.codigo = ft.pessoa
 where p.cpfcnpj = {{cpf}}
   and ft.rp = 'R'
   and ft.status = 'A'
   and ft.tipo = '4'
 order by ft.vencimento asc`;

export const STORES_TABLE = {
  name: 'Lojas',
  columns: [
    'estado',
    'uf',
    'loja',
    'cidade',
    'telefone',
    'instagram',
    'facebook',
  ],
  // Example rows: replace with the real store list (today kept in Google Sheets).
  rows: [
    store('Tocantins', 'TO', '01', 'Palmas', '5563900000001'),
    store('Tocantins', 'TO', '02', 'Araguaína', '5563900000002'),
    store('Tocantins', 'TO', '03', 'Gurupi', '5563900000003'),
    store('Goiás', 'GO', '10', 'Goiânia', '5562900000010'),
    store('Maranhão', 'MA', '20', 'Imperatriz', '5599900000020'),
    store('Pará', 'PA', '30', 'Marabá', '5594900000030'),
  ],
};

const linkBlock = (label, text, linkLabel, url) => ({
  type: 'message',
  label,
  text,
  link: { label: linkLabel, url },
  next: 'mais_alguma_coisa',
});

const lauraGraph = storesTableId => ({
  start: 'menu_inicial',
  nodes: {
    menu_inicial: {
      type: 'menu',
      label: 'Menu inicial',
      text: 'Olá, *{{contact.name}}*! 😄\nSou a Laura, assistente virtual do Grupo TopFama. Como posso ajudar?',
      back: false,
      options: [
        { label: 'Falar com vendedor', next: 'escolher_estado' },
        { label: 'Solicite TopFama Card', next: 'topcard' },
        { label: 'TopDelivery', next: 'topdelivery' },
        { label: 'Pagar pelo Pix', next: 'pix' },
        { label: 'Renegocie suas Parcelas', next: 'renegociacao' },
        { label: 'Falar com Atendimento', next: 'atendimento' },
        { label: 'Compra segura', next: 'compra_segura' },
        { label: 'Trabalhe Conosco', next: 'trabalhe_conosco' },
        { label: 'Baixar o App', next: 'baixar_app' },
        { label: 'Consultar parcelas', next: 'pedir_cpf' },
      ],
    },
    escolher_estado: {
      type: 'table_menu',
      label: 'Escolher estado',
      text: 'Em qual estado você deseja atendimento?',
      table_id: storesTableId,
      column: 'estado',
      filter_column: '',
      filter_variable: '',
      variable: 'estado',
      back: true,
      next: 'escolher_loja',
    },
    escolher_loja: {
      type: 'table_search',
      label: 'Escolher loja',
      text: '*Lojas em {{estado}}*\n\nDigite o código da loja para ver o contato e as redes sociais.',
      table_id: storesTableId,
      filter_column: 'estado',
      filter_variable: 'estado',
      search_columns: ['loja', 'cidade'],
      list_template: '*{{loja}}* - {{cidade}}',
      variable: 'loja',
      not_found_text:
        'Não encontrei essa loja. Digite o código exibido na lista ou o nome da cidade. Para voltar à seleção de estados, digite *0*.',
      back: true,
      next: 'contato_loja',
    },
    contato_loja: {
      type: 'message',
      label: 'Contato da loja',
      text: 'Aqui está o contato da *TopFama* de *{{loja.cidade}}*! 😊\n\nAcompanhe a loja nas redes sociais para ficar por dentro das novidades.\n\n👉 Instagram: {{loja.instagram}}\n👉 Facebook: {{loja.facebook}}',
      contact: {
        name: 'TopFama {{loja.cidade}} - {{loja.uf}}',
        phone: '{{loja.telefone}}',
      },
      next: 'mais_alguma_coisa',
    },
    topcard: linkBlock(
      'TopFama Card',
      'Solicite seu *TopFama Card* e aproveite as vantagens de ser cliente TopFama!\n\nVocê pode parcelar em até *12x* ou ter até *5 meses para começar a pagar*.\n\nPreencha seus dados no portal; nossa equipe informará os próximos passos para *análise do limite*.',
      'Solicitar TopFama Card',
      'https://topcard.lojastopfama.com.br'
    ),
    topdelivery: {
      type: 'message',
      label: 'TopDelivery',
      text: 'Com o TopDelivery, você escolhe suas peças e pode retirar na loja ou receber em casa.\n\nEm seguida, selecione o estado para encontrar uma loja e falar com um vendedor.',
      next: 'escolher_estado',
    },
    pix: linkBlock(
      'Pagar pelo Pix',
      'Para pagar suas parcelas pelo Pix, acesse o link abaixo.',
      'Acessar Pix',
      'https://pix.grupotopfama.com.br/'
    ),
    renegociacao: linkBlock(
      'Renegociação',
      'Para renegociar suas parcelas, acesse o link abaixo.',
      'Renegociar parcelas',
      'https://renegociacao.lojastopfama.com.br/'
    ),
    atendimento: {
      type: 'handoff',
      label: 'Falar com atendimento',
      text: 'Certo! Vou te transferir para um de nossos atendentes. Aguarde um instante, por favor. 😊',
      team_id: '',
      assignee_id: '',
      labels: [],
    },
    compra_segura: linkBlock(
      'Compra Segura',
      '*Compra Segura TopFama*, suas *parcelas protegidas* em caso de ocorrências, e você ainda concorre a sorteios semanais de *R$ 1.000,00*. Para contratar basta solicitar numa de nossas mais de *90 lojas*.\n\nPara *acionar o seguro* entre em contato com os *números abaixo*, atendimento de *segunda a sábado* das 8h às 20h.\n\n*0800 011 8080* ou *(11) 98272-0690* (WhatsApp)',
      'WhatsApp do seguro',
      'https://wa.me/5511982720690'
    ),
    trabalhe_conosco: linkBlock(
      'Trabalhe conosco',
      'Que bom saber do seu interesse em fazer parte do time TopFama! 😊\n\nConheça nossas oportunidades e cadastre seu currículo pelo link abaixo. Se surgir uma vaga compatível com seu perfil, nosso time *TopFama* entrará em contato.',
      'Ver oportunidades',
      'https://lojastopfama.com.br/trabalheconosco/'
    ),
    baixar_app: linkBlock(
      'Baixar o app',
      'Tenha a TopFama no seu celular!\n\nAcesse o link abaixo para baixar o app.',
      'Baixar app',
      'https://lojastopfama.com.br/app/'
    ),
    pedir_cpf: {
      type: 'question',
      label: 'Pedir CPF',
      text: 'Para consultar suas parcelas, informe seu CPF no formato 000.000.000-00.',
      variable: 'cpf',
      validation: 'cpf',
      invalid_text:
        'O CPF informado parece inválido.\n\nConfira e envie novamente no formato 000.000.000-00.\n\nPara sair, digite *0*.',
      back: true,
      next: 'consultar_parcelas',
    },
    consultar_parcelas: {
      type: 'db_query',
      label: 'Consultar parcelas no SETA',
      credential_id: '',
      sql: PARCELAS_SQL,
      columns: ['vencimento', 'valor', 'documento'],
      column_formats: { vencimento: 'date', valor: 'money', documento: 'text' },
      text: 'Olá! Identificamos as seguintes parcelas em aberto em seu cadastro:',
      list_template:
        '- *{{numero}}. Documento:* {{documento}}\n   *Vencimento:* {{vencimento}}\n   *Valor:* {{valor}}',
      footer:
        'Total em aberto: *{{soma.valor}}*\n\nPara pagar via _Pix_, acesse a opção inicial *Pagar pelo Pix*. Caso prefira utilizar outro método de pagamento, procure *uma de nossas lojas.*',
      not_found_text:
        'Não encontramos parcelas em aberto para o CPF informado. 😊',
      next: 'apos_parcelas',
      error_next: 'erro_parcelas',
    },
    apos_parcelas: {
      type: 'menu',
      label: 'Depois das parcelas',
      text: 'Como deseja continuar?',
      back: false,
      options: [
        { label: 'Pagar com Pix', next: 'pix' },
        { label: 'Renegociar débitos', next: 'renegociacao' },
        { label: 'Voltar ao início', next: 'menu_inicial' },
      ],
    },
    erro_parcelas: {
      type: 'message',
      label: 'Erro na consulta',
      text: 'Não consegui consultar suas parcelas agora. Tente novamente em alguns minutos.',
      next: 'mais_alguma_coisa',
    },
    mais_alguma_coisa: {
      type: 'menu',
      label: 'Algo mais?',
      text: 'Para continuar o atendimento, escolha uma opção.',
      back: false,
      options: [
        { label: 'Voltar ao início', next: 'menu_inicial' },
        { label: 'Encerrar', next: 'encerrar' },
      ],
    },
    encerrar: {
      type: 'end',
      label: 'Encerrar',
      text: 'Obrigada pelo contato! Quando precisar, é só enviar uma nova mensagem. Até logo! 💙',
    },
  },
});

const blankGraph = () => ({
  start: 'inicio',
  nodes: {
    inicio: {
      type: 'menu',
      label: 'Menu inicial',
      text: 'Olá, *{{contact.name}}*! Como posso ajudar?',
      back: false,
      options: [{ label: 'Falar com atendimento', next: 'atendimento' }],
    },
    atendimento: {
      type: 'handoff',
      label: 'Falar com atendimento',
      text: 'Vou te transferir para um de nossos atendentes. Aguarde um instante, por favor.',
      team_id: '',
      assignee_id: '',
      labels: [],
    },
  },
});

const INACTIVITY_MESSAGE =
  'Como ficamos mais de 30 minutos sem receber uma mensagem sua, estamos encerrando este atendimento automático.\n\nQuando precisar, é só enviar uma nova mensagem.\n\nAté logo! 💙';

export const TEMPLATES = [
  {
    id: 'blank',
    icon: 'i-lucide-file-plus-2',
    needsStoresTable: false,
    graph: blankGraph,
    settings: {},
  },
  {
    id: 'laura_cloud',
    icon: 'i-lucide-list',
    needsStoresTable: true,
    graph: lauraGraph,
    settings: {
      reply_mode: 'native_menu',
      menu_timeout_minutes: 30,
      inactivity_minutes: 30,
      inactivity_message: INACTIVITY_MESSAGE,
    },
  },
  {
    id: 'laura_evolution',
    icon: 'i-lucide-keyboard',
    needsStoresTable: true,
    graph: lauraGraph,
    settings: {
      reply_mode: 'numbered_text',
      menu_timeout_minutes: 5,
      inactivity_minutes: 30,
      inactivity_message: INACTIVITY_MESSAGE,
      unrecognized_message:
        'Não reconheci essa mensagem.\n\nPor favor, digite o número de uma das opções da mensagem acima.',
    },
  },
];
