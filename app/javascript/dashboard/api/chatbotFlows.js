/* global axios */
import ApiClient from './ApiClient';

class ChatbotFlowsAPI extends ApiClient {
  constructor() {
    super('chatbot_flows', { accountScoped: true });
  }

  publish(id) {
    return axios.post(`${this.url}/${id}/publish`);
  }

  pause(id) {
    return axios.post(`${this.url}/${id}/pause`);
  }
}

export default new ChatbotFlowsAPI();
