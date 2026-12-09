# "Condição" block: the first rule that matches decides the next block, otherwise `else_next`.
class Chatbot::ConditionEvaluator
  OPERATORS = %w[equals not_equals contains present blank].freeze

  def initialize(session, node)
    @session = session
    @node = node
  end

  def next_node_id
    rule = @node['rules'].find { |candidate| matches?(candidate) }
    rule ? rule['next'] : @node['else_next']
  end

  private

  def matches?(rule)
    actual = @session.variables.dig(*rule['variable'].to_s.split('.')).to_s.downcase
    expected = rule['value'].to_s.downcase

    case rule['operator']
    when 'equals' then actual == expected
    when 'not_equals' then actual != expected
    when 'contains' then actual.include?(expected)
    when 'present' then actual.present?
    when 'blank' then actual.blank?
    end
  end
end
