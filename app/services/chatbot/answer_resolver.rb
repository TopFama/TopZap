# Turns the customer's reply to a waiting block into the next block id.
# Accepts the option number typed in text menus and the option title sent back by native
# WhatsApp lists/buttons. Returns nil when the reply does not answer the block.
class Chatbot::AnswerResolver
  # These blocks answer an invalid reply themselves (e.g. "CPF inválido"), so the runner
  # must not send its generic "não reconheci" message on top.
  SELF_REPLYING_TYPES = %w[question table_search].freeze

  attr_reader :choice_label

  def self.table_menu_values(session, node)
    table = session.account.chatbot_data_tables.find(node['table_id'])
    rows = table.where_equals(node['filter_column'], session.variables[node['filter_variable']])
    rows.pluck(node['column']).compact_blank.uniq.sort
  end

  def initialize(session, node, input)
    @session = session
    @node = node
    @input = input
  end

  def next_node_id
    return if @input.blank?

    case @node['type']
    when 'menu' then resolve_menu
    when 'table_menu' then resolve_table_menu
    when 'question' then resolve_question
    when 'table_search' then resolve_table_search
    end
  end

  private

  def resolve_menu
    option = pick(@node['options'].pluck('label'))&.then { |index| @node['options'][index] }
    return if option.nil?

    @choice_label = option['label']
    option['next']
  end

  def resolve_table_menu
    values = self.class.table_menu_values(@session, @node)
    index = pick(values)
    return if index.nil?

    @choice_label = values[index]
    @session.variables[@node['variable']] = values[index]
    @node['next']
  end

  def resolve_question
    value = Chatbot::InputValidator.new(@node['validation']).normalize(@input)
    return invalid(@node['invalid_text']) if value.nil?

    @choice_label = @node['label']
    @session.variables[@node['variable']] = value
    @node['next']
  end

  def resolve_table_search
    matches = Chatbot::TableSearch.new(@session, @node).matches(@input)
    return invalid(@node['not_found_text']) if matches.empty?
    return invalid(@node['ambiguous_text'].presence || @node['not_found_text']) if matches.size > 1

    @choice_label = matches.first[@node['search_columns'].first]
    @session.variables[@node['variable']] = matches.first
    @node['next']
  end

  # Index of the chosen label: by its 1-based number or by its exact title (native replies).
  def pick(labels)
    if @input.match?(/\A\d{1,2}\z/)
      index = @input.to_i - 1
      return index if index >= 0 && index < labels.size
    end
    labels.index { |label| label.to_s.casecmp?(@input) || label.to_s.truncate(Chatbot::GraphValidator::MAX_OPTION_LABEL).casecmp?(@input) }
  end

  def invalid(text)
    Chatbot::Messenger.new(@session).text(text) if text.present?
    nil
  end
end
