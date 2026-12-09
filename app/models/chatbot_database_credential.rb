# Connection to an external PostgreSQL database (e.g. the ERP) that "Consulta ao banco"
# chatbot blocks read from. The password never leaves the server.
class ChatbotDatabaseCredential < ApplicationRecord
  SSL_MODES = %w[disable allow prefer require verify-ca verify-full].freeze

  belongs_to :account

  encrypts :password if Chatwoot.encryption_configured?

  validates :name, presence: true, uniqueness: { scope: :account_id }
  validates :host, :database, :username, presence: true
  validates :port, numericality: { only_integer: true, in: 1..65_535 }
  validates :ssl_mode, inclusion: { in: SSL_MODES }

  def connection_params
    { host: host, port: port, dbname: database, user: username, password: password, sslmode: ssl_mode }
  end
end
