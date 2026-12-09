// Runs a chatbot graph in the browser for the "Testar" preview. Mirrors Chatbot::Runner on the
// server: nothing is sent to a real customer. External actions always follow the success path.
import { MAX_OPTION_LABEL } from './blocks';

const MAX_STEPS = 25;
const BACK_KEY = '0';

const normalize = value =>
  String(value ?? '')
    .normalize('NFD')
    .replace(/\p{Diacritic}/gu, '')
    .toUpperCase()
    .replace(/\s+/g, ' ')
    .trim();

const searchKey = value => {
  const text = normalize(value).replace(/^LOJA /, '');
  return /^\d+$/.test(text) ? String(Number(text)) : text;
};

const isValidCpf = digits => {
  if (digits.length !== 11 || /^(\d)\1{10}$/.test(digits)) return false;
  return [9, 10].every(size => {
    const sum = [...digits.slice(0, size)].reduce(
      (total, digit, index) => total + Number(digit) * (size + 1 - index),
      0
    );
    const rest = (sum * 10) % 11;
    return (rest === 10 ? 0 : rest) === Number(digits[size]);
  });
};

const validators = {
  text: input => input || null,
  number: input => input.replace(/[^\d,.-]/g, '') || null,
  cpf: input => {
    const digits = input.replace(/\D/g, '');
    if (!isValidCpf(digits)) return null;
    return digits.replace(/(\d{3})(\d{3})(\d{3})(\d{2})/, '$1.$2.$3-$4');
  },
  email: input => (/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(input) ? input : null),
  date: input => (/^\d{2}\/\d{2}\/\d{4}$/.test(input) ? input : null),
};

const dig = (source, path) =>
  path.split('.').reduce((current, key) => current?.[key], source);

export class ChatbotSimulator {
  constructor({ graph, tables, nativeMenu, labels, contactName }) {
    this.graph = graph;
    this.tables = tables;
    this.nativeMenu = nativeMenu;
    this.labels = labels;
    this.contactName = contactName;
    this.reset();
  }

  reset() {
    this.messages = [];
    this.variables = {};
    this.stack = [];
    this.currentId = null;
    this.status = 'idle';
  }

  get node() {
    return this.graph.nodes[this.currentId];
  }

  send(input) {
    const text = input.trim();
    if (!text) return;
    if (this.status !== 'active') {
      this.reset();
      this.messages.push({ from: 'customer', text });
      this.status = 'active';
      this.run(this.graph.start);
      return;
    }
    this.messages.push({ from: 'customer', text });
    if (text === BACK_KEY && this.node.back && this.stack.length) {
      this.run(this.stack.pop());
      return;
    }
    const target = this.resolve(text);
    if (!target) return;
    this.stack.push(this.currentId);
    this.run(target);
  }

  interpolate(template) {
    return String(template ?? '').replace(
      /\{\{\s*([\w.]+)\s*\}\}/g,
      (_, path) =>
        path === 'contact.name'
          ? this.contactName
          : (dig(this.variables, path) ?? '')
    );
  }

  bot(text, options) {
    if (!text && !options) return;
    this.messages.push({ from: 'bot', text: this.interpolate(text), options });
  }

  system(text) {
    this.messages.push({ from: 'system', text });
  }

  menu(text, options, back) {
    const all = back
      ? [...options, { key: BACK_KEY, label: this.labels.back }]
      : options;
    if (this.nativeMenu) {
      this.bot(text, all);
      return;
    }
    const lines = all.map(option => `*${option.key}* - ${option.label}`);
    this.bot(`${text}\n\n${lines.join('\n')}\n\n_${this.labels.typeNumber}_`);
  }

  tableRows(node) {
    const table = this.tables.find(item => item.id === Number(node.table_id));
    if (!table) return [];
    if (!node.filter_column) return table.rows;
    const wanted = normalize(this.variables[node.filter_variable]);
    return table.rows.filter(
      row => normalize(row[node.filter_column]) === wanted
    );
  }

  tableMenuValues(node) {
    const values = this.tableRows(node)
      .map(row => row[node.column])
      .filter(Boolean);
    return [...new Set(values)].sort();
  }

  // eslint-disable-next-line class-methods-use-this
  pick(labels, input) {
    if (/^\d{1,2}$/.test(input)) {
      const index = Number(input) - 1;
      if (index >= 0 && index < labels.length) return index;
    }
    const wanted = input.toLowerCase();
    return labels.findIndex(label =>
      [label, label.slice(0, MAX_OPTION_LABEL)].some(
        candidate => candidate.toLowerCase() === wanted
      )
    );
  }

  resolve(input) {
    const { node } = this;
    if (node.type === 'menu') {
      const index = this.pick(
        node.options.map(option => option.label),
        input
      );
      return index < 0 ? this.unrecognized() : node.options[index].next;
    }
    if (node.type === 'table_menu') {
      const values = this.tableMenuValues(node);
      const index = this.pick(values, input);
      if (index < 0) return this.unrecognized();
      this.variables[node.variable] = values[index];
      return node.next;
    }
    if (node.type === 'question') {
      const value = validators[node.validation](input);
      if (value === null) {
        this.bot(node.invalid_text);
        return null;
      }
      this.variables[node.variable] = value;
      return node.next;
    }
    return this.resolveSearch(node, input);
  }

  resolveSearch(node, input) {
    const wanted = searchKey(input);
    const rows = this.tableRows(node);
    const columns = node.search_columns;
    let matches = rows.filter(row =>
      columns.some(column => searchKey(row[column]) === wanted)
    );
    if (!matches.length && wanted.length >= 3) {
      matches = rows.filter(row =>
        columns.some(column => searchKey(row[column]).includes(wanted))
      );
    }
    if (matches.length !== 1) {
      this.bot(node.not_found_text);
      return null;
    }
    [this.variables[node.variable]] = matches;
    return node.next;
  }

  unrecognized() {
    this.bot(this.labels.unrecognized);
    this.run(this.currentId);
    return null;
  }

  run(startId) {
    let id = startId;
    for (let step = 0; step < MAX_STEPS && id; step += 1) {
      this.currentId = id;
      if (!this.node) {
        this.system(this.labels.missingBlock);
        this.status = 'finished';
        return;
      }
      id = this.execute(this.node);
    }
  }

  execute(node) {
    switch (node.type) {
      case 'message':
        this.bot(node.text);
        if (node.link?.url) this.bot(`👉 ${node.link.label}: ${node.link.url}`);
        if (node.contact?.phone)
          this.bot(`📇 *${node.contact.name}*\n${node.contact.phone}`);
        return node.next;
      case 'menu':
        this.menu(
          node.text,
          node.options.map((option, index) => ({
            key: String(index + 1),
            label: option.label,
          })),
          node.back
        );
        return null;
      case 'question':
        this.bot(node.text);
        return null;
      case 'table_menu':
        this.menu(
          node.text,
          this.tableMenuValues(node).map((label, index) => ({
            key: String(index + 1),
            label,
          })),
          node.back
        );
        return null;
      case 'table_search':
        this.bot(
          [this.interpolate(node.text), this.listing(node)]
            .filter(Boolean)
            .join('\n\n')
        );
        return null;
      case 'condition': {
        const rule = node.rules.find(candidate => this.matches(candidate));
        return rule ? rule.next : node.else_next;
      }
      case 'webhook':
        this.system(this.labels.webhook);
        return node.next;
      case 'db_query':
        this.system(this.labels.dbQuery);
        return node.next;
      case 'handoff':
        this.bot(node.text);
        this.system(this.labels.handoff);
        this.status = 'finished';
        return null;
      default:
        this.bot(node.text);
        this.system(this.labels.finished);
        this.status = 'finished';
        return null;
    }
  }

  listing(node) {
    return this.tableRows(node)
      .map(row =>
        String(node.list_template || '').replace(
          /\{\{\s*(\w+)\s*\}\}/g,
          (_, column) => row[column] ?? ''
        )
      )
      .join('\n');
  }

  matches(rule) {
    const actual = String(
      dig(this.variables, rule.variable) ?? ''
    ).toLowerCase();
    const expected = String(rule.value ?? '').toLowerCase();
    switch (rule.operator) {
      case 'equals':
        return actual === expected;
      case 'not_equals':
        return actual !== expected;
      case 'contains':
        return actual.includes(expected);
      case 'present':
        return actual !== '';
      default:
        return actual === '';
    }
  }
}
