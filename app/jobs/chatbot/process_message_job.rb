class Chatbot::ProcessMessageJob < ApplicationJob
  queue_as :high

  def perform(flow, message)
    conversation = message.conversation
    conversation.with_lock do
      return unless conversation.pending?

      Chatbot::Runner.new(flow, conversation).handle(message)
    end
  end
end
