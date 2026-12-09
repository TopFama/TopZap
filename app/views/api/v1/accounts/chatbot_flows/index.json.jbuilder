json.array! @chatbot_flows do |chatbot_flow|
  json.partial! 'api/v1/models/chatbot_flow', formats: [:json], resource: chatbot_flow
end
