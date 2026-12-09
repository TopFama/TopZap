import ApiClient from './ApiClient';

class ChatbotDataTablesAPI extends ApiClient {
  constructor() {
    super('chatbot_data_tables', { accountScoped: true });
  }
}

export default new ChatbotDataTablesAPI();
