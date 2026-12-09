# Hands every customer message of a bot conversation (status pending) to the inbox's published flow.
class ChatbotFlowListener < BaseListener
  def message_created(event)
    message = extract_message_and_account(event)[0]
    return unless message.incoming? && message.conversation.pending?

    flow = ChatbotFlow.running.find_by(inbox_id: message.inbox_id)
    Chatbot::ProcessMessageJob.perform_later(flow, message) if flow
  end
end
