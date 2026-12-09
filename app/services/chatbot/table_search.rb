# Rows of a "Lista dinâmica com busca" block: lists them and finds the one the customer typed
# (by code, e.g. "12" matches "012", or by any searchable text, e.g. the city name).
class Chatbot::TableSearch
  def initialize(session, node)
    @session = session
    @node = node
    @table = session.account.chatbot_data_tables.find(node['table_id'])
  end

  def rows
    @rows ||= @table.where_equals(@node['filter_column'], @session.variables[@node['filter_variable']])
  end

  def listing
    Chatbot::Messenger.new(@session).interpolate_row_list(rows, @node['list_template'])
  end

  def matches(input)
    wanted = normalize(input)
    exact = rows.select { |row| columns.any? { |column| normalize(row[column]) == wanted } }
    return exact if exact.any? || wanted.size < 3

    rows.select { |row| columns.any? { |column| normalize(row[column]).include?(wanted) } }
  end

  private

  def columns
    @node['search_columns']
  end

  def normalize(value)
    text = @table.normalize(value).delete_prefix('LOJA ').strip
    text.match?(/\A\d+\z/) ? text.to_i.to_s : text
  end
end
