class Chatbot::ProcessMessageJob < ApplicationJob
  queue_as :high

  def perform(flow, message)
    conversation = message.conversation
    conversation.with_lock do
      return unless conversation.pending?

      # Menu hints and the handoff note follow the account language, not the server default.
      I18n.with_locale(conversation.account.locale || I18n.default_locale) do
        Chatbot::Runner.new(flow, conversation).handle(message)
      end
    end
  end
end
