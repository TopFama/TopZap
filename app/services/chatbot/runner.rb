# Moves a conversation through the published chatbot graph, one customer message at a time.
#
# Blocks that wait for the customer (menu, question, table_menu, table_search) stop the run;
# the next incoming message resolves the answer and continues from there.
class Chatbot::Runner
  MAX_STEPS = 25

  def initialize(flow, conversation)
    @flow = flow
    @conversation = conversation
  end

  def handle(message)
    @session = ChatbotSession.find_by(conversation: @conversation)
    return start! if @session.nil? || !@session.active? || menu_expired?

    @messenger = Chatbot::Messenger.new(@session)
    @session.last_activity_at = Time.current
    answer(message.content.to_s.strip)
    @session.save!
    schedule_inactivity_check
  end

  private

  def start!
    @session&.destroy!
    version = @flow.published_version
    @session = ChatbotSession.create!(account: @flow.account, chatbot_flow: @flow, chatbot_flow_version: version,
                                      conversation: @conversation, current_node_id: version.graph['start'],
                                      last_activity_at: Time.current)
    @messenger = Chatbot::Messenger.new(@session)
    run(@session.current_node_id)
    @session.save!
    schedule_inactivity_check
  end

  def menu_expired?
    @session.last_activity_at < @flow.setting(:menu_timeout_minutes).to_i.minutes.ago
  end

  def answer(input)
    node = @session.node
    return go_back if input == Chatbot::Messenger::BACK_KEY && node['back'] && @session.stack.any?

    resolver = Chatbot::AnswerResolver.new(@session, node, input)
    target = resolver.next_node_id
    return unrecognized(node) if target.nil?

    @session.trail << { 'node' => @session.current_node_id, 'label' => resolver.choice_label }
    @session.stack << @session.current_node_id
    run(target)
  end

  def go_back
    run(@session.stack.pop)
  end

  def unrecognized(node)
    return if Chatbot::AnswerResolver::SELF_REPLYING_TYPES.include?(node['type'])

    cooldown = @flow.setting(:unrecognized_cooldown_minutes).to_i.minutes
    return if @session.unrecognized_at&.after?(cooldown.ago)

    @session.unrecognized_at = Time.current
    @messenger.text(@flow.setting(:unrecognized_message))
    run(@session.current_node_id)
  end

  def run(node_id)
    MAX_STEPS.times do
      @session.current_node_id = node_id
      node_id = execute(@session.node)
      return if node_id.nil?
    end
    raise "Chatbot flow #{@flow.id} looped more than #{MAX_STEPS} blocks"
  end

  # Returns the next node id, or nil when the run must stop and wait.
  def execute(node)
    case node['type']
    when 'message' then deliver_message(node)
    when 'menu' then @messenger.menu(node['text'], menu_options(node), back: node['back']) && nil
    when 'question' then @messenger.text(node['text']) && nil
    when 'table_search' then deliver_table_search(node)
    when 'table_menu' then deliver_table_menu(node)
    when 'condition' then Chatbot::ConditionEvaluator.new(@session, node).next_node_id
    when 'webhook' then Chatbot::WebhookCaller.new(@session, node).perform
    when 'db_query' then Chatbot::DatabaseLookup.new(@session, node).perform
    when 'handoff' then handoff(node)
    when 'end' then finish(node)
    end
  end

  def deliver_message(node)
    @messenger.text(node['text'])
    @messenger.link(node.dig('link', 'label'), node.dig('link', 'url')) if node.dig('link', 'url').present?
    @messenger.contact(node.dig('contact', 'name'), node.dig('contact', 'phone')) if node.dig('contact', 'phone').present?
    node['next']
  end

  def menu_options(node)
    node['options'].each_with_index.map do |option, index|
      { 'key' => (index + 1).to_s, 'label' => option['label'], 'description' => option['description'] }
    end
  end

  def deliver_table_menu(node)
    values = Chatbot::AnswerResolver.table_menu_values(@session, node)
    options = values.each_with_index.map { |value, index| { 'key' => (index + 1).to_s, 'label' => value } }
    @messenger.menu(node['text'], options, back: node['back'])
    nil
  end

  def deliver_table_search(node)
    listing = Chatbot::TableSearch.new(@session, node).listing
    @messenger.text([node['text'], listing].compact_blank.join("\n\n"))
    nil
  end

  def handoff(node)
    @messenger.text(node['text'])
    Chatbot::HandoffService.new(@session, node).perform
    @session.status = :handed_off
    nil
  end

  def finish(node)
    @messenger.text(node['text'])
    @session.status = :finished
    nil
  end

  def schedule_inactivity_check
    return unless @session.active?

    Chatbot::InactivityJob.set(wait: @flow.setting(:inactivity_minutes).to_i.minutes)
                          .perform_later(@session.id, @session.last_activity_at.iso8601(6))
  end
end
