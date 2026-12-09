// Mirrors Chatbot::DatabaseQuery / Chatbot::DatabaseLookup so the editor can preview the message.
export const SSL_MODES = [
  'disable',
  'allow',
  'prefer',
  'require',
  'verify-ca',
  'verify-full',
];
export const COLUMN_FORMATS = ['text', 'date', 'money'];

export const sqlPlaceholders = sql => [
  ...new Set(
    [...(sql || '').matchAll(/\{\{\s*([\w.]+)\s*\}\}/g)].map(match => match[1])
  ),
];

const toNumber = value => Number(String(value).replace(',', '.')) || 0;
const isNumeric = value =>
  value !== null && value !== '' && !Number.isNaN(Number(value));

export const formatValue = (value, format) => {
  if (value === null || value === undefined) return '';
  if (format === 'date') {
    const [year, month, day] = String(value).slice(0, 10).split('-');
    return day ? `${day}/${month}/${year}` : String(value);
  }
  if (format === 'money')
    return toNumber(value).toLocaleString('pt-BR', {
      style: 'currency',
      currency: 'BRL',
    });
  return String(value).trim();
};

const fill = (template, values) =>
  (template || '').replace(/\{\{\s*([\w.]+)\s*\}\}/g, (match, name) =>
    name in values ? values[name] : match
  );

// Columns that can be summed in the intro and closing texts ({{soma.<coluna>}}).
export const numericColumns = rows =>
  Object.keys(rows[0] || {}).filter(column =>
    rows.every(row => isNumeric(row[column]))
  );

export const buildMessage = (block, rows) => {
  if (!rows.length) return block.not_found_text || '';
  const formats = block.column_formats || {};
  const totals = { quantidade: rows.length };
  numericColumns(rows).forEach(column => {
    totals[`soma.${column}`] = formatValue(
      rows.reduce((sum, row) => sum + toNumber(row[column]), 0),
      formats[column] || 'money'
    );
  });
  const entries = rows.map((row, index) => {
    const values = { numero: index + 1 };
    Object.keys(row).forEach(column => {
      values[column] = formatValue(row[column], formats[column]);
    });
    return fill(block.list_template, values);
  });
  return [
    fill(block.text, totals),
    entries.join('\n\n'),
    fill(block.footer, totals),
  ]
    .filter(Boolean)
    .join('\n\n');
};
