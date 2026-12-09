# Checks a chatbot graph before it is published. Messages are in pt-BR because they are shown
# as-is in the editor next to the offending block.
#
# Graph shape:
#   { "start" => "node_id", "nodes" => { "node_id" => { "type" => "...", "label" => "...", ... } } }
class Chatbot::GraphValidator
  NODE_TYPES = %w[message menu question condition table_menu table_search webhook db_query handoff end].freeze
  WAITING_TYPES = %w[menu question table_menu table_search].freeze
  VALIDATIONS = %w[text number cpf email date].freeze
  MAX_MENU_OPTIONS = 10
  MAX_OPTION_LABEL = 24

  def initialize(graph)
    @graph = graph || {}
    @nodes = @graph['nodes'] || {}
  end

  def errors
    @errors = []
    @errors << 'Defina o bloco inicial' unless @nodes.key?(@graph['start'])
    @nodes.each { |id, node| validate_node(id, node) }
    @errors
  end

  private

  def validate_node(id, node)
    label = node['label'].presence || id
    return @errors << "#{label}: tipo de bloco desconhecido" unless NODE_TYPES.include?(node['type'])

    send("validate_#{node['type']}", label, node)
  end

  def validate_message(label, node)
    require_text(label, node) if node['link'].blank? && node['contact'].blank?
    require_next(label, node['next'])
  end

  def validate_menu(label, node)
    require_text(label, node)
    options = node['options'] || []
    @errors << "#{label}: adicione ao menos uma opção" if options.empty?
    @errors << "#{label}: no máximo #{MAX_MENU_OPTIONS} opções por menu" if options.size > MAX_MENU_OPTIONS
    @errors << "#{label}: há opções com o mesmo texto" if options.map { |o| o['label'].to_s.downcase }.uniq.size != options.size
    options.each do |option|
      @errors << "#{label}: opção sem texto" if option['label'].blank?
      @errors << "#{label}: \"#{option['label']}\" passa de #{MAX_OPTION_LABEL} caracteres" if option['label'].to_s.size > MAX_OPTION_LABEL
      require_next("#{label} › #{option['label']}", option['next'])
    end
  end

  def validate_question(label, node)
    require_text(label, node)
    @errors << "#{label}: informe onde guardar a resposta" if node['variable'].blank?
    @errors << "#{label}: validação inválida" unless VALIDATIONS.include?(node['validation'])
    require_next(label, node['next'])
  end

  def validate_condition(label, node)
    @errors << "#{label}: adicione ao menos uma regra" if node['rules'].blank?
    (node['rules'] || []).each { |rule| require_next("#{label} › regra", rule['next']) }
    require_next("#{label} › senão", node['else_next'])
  end

  def validate_table_menu(label, node)
    require_text(label, node)
    @errors << "#{label}: escolha a tabela e a coluna" if node['table_id'].blank? || node['column'].blank?
    @errors << "#{label}: informe onde guardar a escolha" if node['variable'].blank?
    require_next(label, node['next'])
  end

  def validate_table_search(label, node)
    require_text(label, node)
    @errors << "#{label}: escolha a tabela" if node['table_id'].blank?
    @errors << "#{label}: informe as colunas de busca" if node['search_columns'].blank?
    @errors << "#{label}: informe onde guardar o resultado" if node['variable'].blank?
    require_next(label, node['next'])
  end

  def validate_webhook(label, node)
    @errors << "#{label}: informe a URL https" unless node['url'].to_s.start_with?('https://')
    require_next(label, node['next'])
    require_next("#{label} › erro", node['error_next'])
  end

  def validate_db_query(label, node)
    @errors << "#{label}: escolha a conexão com o banco" if node['credential_id'].blank?
    @errors << "#{label}: escreva a consulta (SELECT)" unless node['sql'].to_s.strip.match?(/\A(select|with)\b/i)
    @errors << "#{label}: defina como mostrar cada linha" if node['list_template'].blank?
    require_next(label, node['next'])
    require_next("#{label} › erro", node['error_next'])
  end

  def validate_handoff(label, node)
    require_text(label, node)
  end

  def validate_end(_label, _node); end

  def require_text(label, node)
    @errors << "#{label}: escreva a mensagem" if node['text'].blank?
  end

  def require_next(label, target)
    @errors << "#{label}: ligue a um próximo bloco" unless @nodes.key?(target)
  end
end
