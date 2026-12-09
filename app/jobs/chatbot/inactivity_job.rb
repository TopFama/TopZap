# Enqueued after every bot reply. If the customer has not answered since, sends the
# configured goodbye and expires the session; the next message starts the flow again.
class Chatbot::InactivityJob < ApplicationJob
  queue_as :low

  def perform(session_id, last_activity_at)
    session = ChatbotSession.find_by(id: session_id)
    return unless session&.active? && session.last_activity_at.iso8601(6) == last_activity_at

    conversation = session.conversation
    Chatbot::Messenger.new(session).text(session.chatbot_flow.setting(:inactivity_message)) if conversation.can_reply?
    session.expired!
  end
end
