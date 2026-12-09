json.array! @chatbot_data_tables do |chatbot_data_table|
  json.partial! 'api/v1/models/chatbot_data_table', formats: [:json], resource: chatbot_data_table
end
