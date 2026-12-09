class ChatbotFlow < ApplicationRecord
  DEFAULT_SETTINGS = {
    'reply_mode' => 'auto',
    'menu_timeout_minutes' => 30,
    'inactivity_minutes' => 30,
    'inactivity_message' => 'Como ficamos um tempo sem receber uma mensagem sua, estamos encerrando este atendimento automático. ' \
                            'Quando precisar, é só enviar uma nova mensagem.',
    'unrecognized_message' => 'Não reconheci essa mensagem. Por favor, escolha uma das opções abaixo.',
    'unrecognized_cooldown_minutes' => 5,
    'reply_delay_ms' => 800
  }.freeze
  REPLY_MODES = %w[auto native_menu numbered_text].freeze

  belongs_to :account
  belongs_to :inbox, optional: true
  has_many :versions, class_name: 'ChatbotFlowVersion', dependent: :destroy_async
  has_many :sessions, class_name: 'ChatbotSession', dependent: :destroy_async

  enum status: { draft: 0, published: 1, paused: 2 }

  validates :name, presence: true, length: { maximum: 120 }
  validates :inbox_id, uniqueness: true, allow_nil: true
  validate :inbox_belongs_to_account
  validate :reply_mode_supported
  validate :ensure_exclusive_bot_provider, if: :published?

  before_validation :apply_default_settings

  scope :running, -> { published.where.not(inbox_id: nil) }

  def setting(key)
    settings.fetch(key.to_s)
  end

  def published_version
    versions.order(number: :desc).first
  end

  def publish!(user)
    problems = Chatbot::GraphValidator.new(graph).errors
    if problems.any?
      errors.add(:graph, problems.join('; '))
      raise ActiveRecord::RecordInvalid, self
    end

    transaction do
      versions.create!(number: (versions.maximum(:number) || 0) + 1, graph: graph, published_by: user)
      update!(status: :published, published_at: Time.current)
    end
  end

  def native_menu?
    case setting(:reply_mode)
    when 'native_menu' then true
    when 'numbered_text' then false
    else inbox&.channel_type == 'Channel::Whatsapp' && inbox.channel.provider == 'whatsapp_cloud'
    end
  end

  private

  def apply_default_settings
    self.settings = DEFAULT_SETTINGS.merge(settings || {})
  end

  def inbox_belongs_to_account
    errors.add(:inbox_id, :invalid) if inbox.present? && inbox.account_id != account_id
  end

  def reply_mode_supported
    errors.add(:settings, :invalid) unless REPLY_MODES.include?(settings['reply_mode'])
  end

  def ensure_exclusive_bot_provider
    provider = inbox&.conflicting_bot_provider(:chatbot_flow)
    errors.add(:base, I18n.t('errors.inboxes.bot_provider_conflict', current_provider: provider, requested_provider: 'Chatbot')) if provider
  end
end
