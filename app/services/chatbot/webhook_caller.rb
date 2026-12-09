# "Ação externa" block: POSTs the collected answers to an HTTPS endpoint (e.g. an n8n webhook
# that queries the ERP). A `message` in the JSON response is sent to the customer and the
# whole response is saved under the block's variable.
class Chatbot::WebhookCaller
  TIMEOUT_SECONDS = 15

  def initialize(session, node)
    @session = session
    @node = node
  end

  def perform
    response = HTTParty.post(@node['url'], body: payload.to_json, timeout: TIMEOUT_SECONDS,
                                           headers: { 'Content-Type' => 'application/json' })
    return @node['error_next'] unless response.success?

    data = response.parsed_response.is_a?(Hash) ? response.parsed_response : {}
    @session.variables[@node['variable']] = data if @node['variable'].present?
    Chatbot::Messenger.new(@session).text(data['message']) if data['message'].is_a?(String)
    @node['next']
  rescue HTTParty::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError, JSON::ParserError
    @node['error_next']
  end

  private

  def payload
    contact = @session.conversation.contact
    { conversation_id: @session.conversation.display_id, inbox_id: @session.conversation.inbox_id,
      contact: { name: contact.name, phone_number: contact.phone_number }, variables: @session.variables }
  end
end
