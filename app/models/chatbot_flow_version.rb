class ChatbotFlowVersion < ApplicationRecord
  belongs_to :chatbot_flow
  belongs_to :published_by, class_name: 'User', optional: true

  validates :number, presence: true, uniqueness: { scope: :chatbot_flow_id }
  validates :graph, presence: true
end
