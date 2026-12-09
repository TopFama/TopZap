# "Consulta ao banco" block: runs the block's SELECT with the customer's answers and sends the
# rows as one message (intro, one entry per row, closing). Each column can be shown as text,
# date or money. Extra placeholders: {{numero}} in a row, {{quantidade}} and {{soma.<coluna>}}
# in the intro and closing.
class Chatbot::DatabaseLookup
  def initialize(session, node)
    @session = session
    @node = node
    @messenger = Chatbot::Messenger.new(session)
  end

  def perform
    rows = query[:rows]
    @session.variables[@node['variable']] = rows.map { |row| row.transform_values { |value| format(value, 'text') } } if @node['variable'].present?
    @messenger.text(rows.empty? ? @node['not_found_text'] : message(rows))
    @node['next']
  rescue Chatbot::DatabaseQuery::Error, ActiveRecord::RecordNotFound => e
    Rails.logger.error("Chatbot database lookup failed (flow #{@session.chatbot_flow_id}): #{e.message}")
    @node['error_next']
  end

  private

  def query
    credential = @session.account.chatbot_database_credentials.find(@node['credential_id'])
    names = Chatbot::DatabaseQuery.placeholders(@node['sql'])
    Chatbot::DatabaseQuery.new(credential, @node['sql']).run(names.index_with { |name| @messenger.interpolate("{{#{name}}}") })
  end

  def message(rows)
    entries = rows.each_with_index.map do |row, index|
      fill(@node['list_template'], row.to_h { |column, value| [column, format(value, formats[column])] }.merge('numero' => index + 1))
    end
    [summary(@node['text'], rows), entries.join(@node['compact'] ? "\n" : "\n\n"), summary(@node['footer'], rows)].compact_blank.join("\n\n")
  end

  def summary(template, rows)
    totals = { 'quantidade' => rows.size }
    rows.first.each_key { |column| totals["soma.#{column}"] = format(rows.sum { |row| row[column].to_d }, formats[column] || 'money') if number?(rows.first[column]) }
    fill(template, totals)
  end

  def fill(template, values)
    template.to_s.gsub(/\{\{\s*([\w.]+)\s*\}\}/) { values.fetch(Regexp.last_match(1)) { Regexp.last_match(0) }.to_s }
  end

  def formats
    @node['column_formats'] || {}
  end

  def number?(value)
    value.is_a?(Numeric)
  end

  def format(value, kind)
    case kind
    when 'date' then value.respond_to?(:strftime) ? value.strftime('%d/%m/%Y') : value.to_s
    when 'money' then ActiveSupport::NumberHelper.number_to_currency(value.to_s.tr(',', '.').to_d, unit: 'R$ ', separator: ',', delimiter: '.')
    else value.is_a?(BigDecimal) ? value.to_s('F') : value.to_s.strip
    end
  end
end
