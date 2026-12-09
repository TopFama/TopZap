json.array! @chatbot_database_credentials do |chatbot_database_credential|
  json.partial! 'api/v1/models/chatbot_database_credential', formats: [:json], resource: chatbot_database_credential
end
