class ChatbotSession < ApplicationRecord
  belongs_to :account
  belongs_to :chatbot_flow
  belongs_to :chatbot_flow_version
  belongs_to :conversation

  enum status: { active: 0, handed_off: 1, finished: 2, expired: 3 }

  validates :conversation_id, uniqueness: true

  def graph
    chatbot_flow_version.graph
  end

  def node
    graph.dig('nodes', current_node_id)
  end

  # Human readable path shown to the agent in the handoff note.
  def path_labels
    trail.map { |step| step['label'] }.compact
  end
end
