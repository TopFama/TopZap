# "Transferir para atendimento" block: routes the conversation to a team/agent, leaves the
# agent a note with what the customer did in the bot, hands the conversation off (pending → open)
# and pushes a `chatbot_handoff` notification to whoever should pick it up.
class Chatbot::HandoffService
  def initialize(session, node)
    @session = session
    @node = node
    @conversation = session.conversation
  end

  def perform
    @conversation.update!(team_id: team&.id, assignee_id: assignee&.id)
    @conversation.add_labels(@node['labels']) if @node['labels'].present?
    Chatbot::Messenger.new(@session).private_note(summary)
    @conversation.bot_handoff!
    notify_agents
  end

  private

  def team
    @team ||= @conversation.account.teams.find_by(id: @node['team_id'])
  end

  def assignee
    @assignee ||= @conversation.inbox.members.find_by(id: @node['assignee_id'])
  end

  def recipients
    return [assignee] if assignee
    return team.members.where(id: @conversation.inbox.members.select(:id)) if team

    @conversation.inbox.members
  end

  def notify_agents
    recipients.each do |agent|
      NotificationBuilder.new(notification_type: 'chatbot_handoff', user: agent, account: @conversation.account,
                              primary_actor: @conversation).perform
    end
  end

  def summary
    lines = ["🤖 #{I18n.t('chatbot.handoff_note.title', flow: @session.chatbot_flow.name)}"]
    lines << "#{I18n.t('chatbot.handoff_note.path')}: #{@session.path_labels.join(' › ')}" if @session.path_labels.any?
    answers = @session.variables.reject { |_key, value| value.is_a?(Hash) || value.is_a?(Array) }
    lines += answers.map { |key, value| "• #{key}: #{value}" }
    lines.join("\n")
  end
end
