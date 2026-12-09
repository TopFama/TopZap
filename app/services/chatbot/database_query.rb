# Runs a read-only SELECT on a customer's PostgreSQL database. `{{variable}}` placeholders
# become bind parameters, so what the customer typed is never concatenated into the SQL.
class Chatbot::DatabaseQuery
  class Error < StandardError; end

  PLACEHOLDER = /'?\{\{\s*([\w.]+)\s*\}\}'?/
  CONNECT_TIMEOUT_SECONDS = 5
  STATEMENT_TIMEOUT_MS = 10_000
  MAX_ROWS = 50

  def self.placeholders(sql)
    sql.to_s.scan(PLACEHOLDER).flatten.uniq
  end

  def initialize(credential, sql)
    @credential = credential
    @sql = sql.to_s.strip.delete_suffix(';')
  end

  # values: { 'cpf' => '529.982.247-25' }. Returns { columns: [...], rows: [{ column => value }] }.
  def run(values)
    raise Error, I18n.t('chatbot.database.only_select') unless @sql.match?(/\A(select|with)\b/i) && @sql.exclude?(';')

    result = with_connection { |connection| connection.exec_params(*statement(values)) }
    { columns: result.fields, rows: result.first(MAX_ROWS) }
  rescue PG::Error => e
    raise Error, e.message.to_s.lines.first.to_s.strip
  end

  def test_connection
    with_connection { |connection| connection.exec('SELECT 1') }
    true
  rescue PG::Error => e
    raise Error, e.message.to_s.lines.first.to_s.strip
  end

  private

  def statement(values)
    binds = []
    sql = @sql.gsub(PLACEHOLDER) do
      binds << values[Regexp.last_match(1)].to_s
      "$#{binds.size}"
    end
    [sql, binds]
  end

  def with_connection
    connection = PG.connect(@credential.connection_params.merge(connect_timeout: CONNECT_TIMEOUT_SECONDS))
    connection.type_map_for_results = PG::BasicTypeMapForResults.new(connection)
    connection.exec("SET statement_timeout = #{STATEMENT_TIMEOUT_MS}")
    connection.transaction do
      connection.exec('SET TRANSACTION READ ONLY')
      yield connection
    end
  ensure
    connection&.close
  end
end
