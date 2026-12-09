// Block catalogue of the chatbot editor. `labelKey`/`hintKey` are i18n keys under CHATBOTS.BLOCKS.
export const BLOCK_TYPES = {
  message: {
    icon: 'i-lucide-message-square-text',
    tone: 'bg-n-blue-3 text-n-blue-11',
    defaults: () => ({ text: '', next: '' }),
  },
  menu: {
    icon: 'i-lucide-list',
    tone: 'bg-n-teal-3 text-n-teal-11',
    defaults: () => ({
      text: '',
      options: [{ label: '', next: '' }],
      back: false,
    }),
  },
  question: {
    icon: 'i-lucide-circle-help',
    tone: 'bg-n-amber-3 text-n-amber-11',
    defaults: () => ({
      text: '',
      variable: '',
      validation: 'text',
      invalid_text: '',
      back: true,
      next: '',
    }),
  },
  condition: {
    icon: 'i-lucide-git-fork',
    tone: 'bg-n-slate-3 text-n-slate-11',
    defaults: () => ({
      rules: [{ variable: '', operator: 'equals', value: '', next: '' }],
      else_next: '',
    }),
  },
  table_menu: {
    icon: 'i-lucide-table-2',
    tone: 'bg-n-teal-3 text-n-teal-11',
    defaults: () => ({
      text: '',
      table_id: '',
      column: '',
      filter_column: '',
      filter_variable: '',
      variable: '',
      back: true,
      next: '',
    }),
  },
  table_search: {
    icon: 'i-lucide-search',
    tone: 'bg-n-teal-3 text-n-teal-11',
    defaults: () => ({
      text: '',
      table_id: '',
      filter_column: '',
      filter_variable: '',
      search_columns: [],
      list_template: '',
      variable: '',
      not_found_text: '',
      back: true,
      next: '',
    }),
  },
  webhook: {
    icon: 'i-lucide-plug-zap',
    tone: 'bg-n-slate-3 text-n-slate-11',
    defaults: () => ({ url: '', variable: '', next: '', error_next: '' }),
  },
  db_query: {
    icon: 'i-lucide-database',
    tone: 'bg-n-slate-3 text-n-slate-11',
    defaults: () => ({
      credential_id: '',
      sql: '',
      columns: [],
      column_formats: {},
      text: '',
      list_template: '',
      footer: '',
      not_found_text: '',
      next: '',
      error_next: '',
    }),
  },
  handoff: {
    icon: 'i-lucide-headset',
    tone: 'bg-n-ruby-3 text-n-ruby-11',
    defaults: () => ({ text: '', team_id: '', assignee_id: '', labels: [] }),
  },
  end: {
    icon: 'i-lucide-flag',
    tone: 'bg-n-slate-3 text-n-slate-11',
    defaults: () => ({ text: '' }),
  },
};

export const WAITING_TYPES = ['menu', 'question', 'table_menu', 'table_search'];
export const VALIDATIONS = ['text', 'number', 'cpf', 'email', 'date'];
export const OPERATORS = [
  'equals',
  'not_equals',
  'contains',
  'present',
  'blank',
];
export const MAX_MENU_OPTIONS = 10;
export const MAX_OPTION_LABEL = 24;

export const newBlockId = () => `b_${Math.random().toString(36).slice(2, 10)}`;

export const createBlock = (type, label) => ({
  type,
  label,
  ...BLOCK_TYPES[type].defaults(),
});

// Every outgoing connection of a block: [{ key, label, target }]
export const blockEdges = block => {
  switch (block.type) {
    case 'menu':
      return block.options.map((option, index) => ({
        key: `options.${index}`,
        label: `${index + 1}`,
        target: option.next,
      }));
    case 'condition':
      return [
        ...block.rules.map((rule, index) => ({
          key: `rules.${index}`,
          label: `${index + 1}`,
          target: rule.next,
        })),
        { key: 'else_next', label: '≠', target: block.else_next },
      ];
    case 'webhook':
    case 'db_query':
      return [
        { key: 'next', label: '✓', target: block.next },
        { key: 'error_next', label: '✕', target: block.error_next },
      ];
    case 'handoff':
    case 'end':
      return [];
    default:
      return [{ key: 'next', label: '', target: block.next }];
  }
};

// Columns of blocks by distance from the start block; unreachable blocks go last.
export const layoutColumns = graph => {
  const depth = {};
  const queue = graph.nodes[graph.start] ? [graph.start] : [];
  if (queue.length) depth[graph.start] = 0;
  while (queue.length) {
    const id = queue.shift();
    blockEdges(graph.nodes[id]).forEach(({ target }) => {
      if (graph.nodes[target] && depth[target] === undefined) {
        depth[target] = depth[id] + 1;
        queue.push(target);
      }
    });
  }
  const columns = [];
  const loose = [];
  Object.keys(graph.nodes).forEach(id => {
    if (depth[id] === undefined) loose.push(id);
    else {
      columns[depth[id]] = columns[depth[id]] || [];
      columns[depth[id]].push(id);
    }
  });
  return { columns, loose };
};

export const graphVariables = graph => {
  const names = Object.values(graph.nodes)
    .map(block => block.variable)
    .filter(Boolean);
  return ['contact.name', ...new Set(names)];
};
