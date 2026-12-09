/* global axios */
import ApiClient from './ApiClient';

class ChatbotDatabaseCredentialsAPI extends ApiClient {
  constructor() {
    super('chatbot_database_credentials', { accountScoped: true });
  }

  test(id) {
    return axios.post(`${this.url}/${id}/test`);
  }

  runQuery(id, sql, values) {
    return axios.post(`${this.url}/${id}/run_query`, { sql, values });
  }
}

export default new ChatbotDatabaseCredentialsAPI();
