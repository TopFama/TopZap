class Api::V1::Accounts::ChatbotDatabaseCredentialsController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_chatbot_database_credential, except: [:index, :create]

  def index
    @chatbot_database_credentials = Current.account.chatbot_database_credentials.order(:name)
  end

  def show; end

  def create
    @chatbot_database_credential = Current.account.chatbot_database_credentials.create!(permitted_params)
  end

  def update
    @chatbot_database_credential.update!(permitted_params.compact_blank)
  end

  def destroy
    @chatbot_database_credential.destroy!
    head :ok
  end

  def test
    Chatbot::DatabaseQuery.new(@chatbot_database_credential, '').test_connection
    head :ok
  rescue Chatbot::DatabaseQuery::Error => e
    render_could_not_create_error(e.message)
  end

  # Runs the SELECT with sample answers so the admin can see the columns before publishing.
  def run_query
    values = params[:values]&.to_unsafe_h || {}
    render json: Chatbot::DatabaseQuery.new(@chatbot_database_credential, params[:sql]).run(values)
  rescue Chatbot::DatabaseQuery::Error => e
    render_could_not_create_error(e.message)
  end

  private

  def fetch_chatbot_database_credential
    @chatbot_database_credential = Current.account.chatbot_database_credentials.find(params[:id])
  end

  def permitted_params
    params.require(:chatbot_database_credential).permit(:name, :host, :port, :database, :username, :password, :ssl_mode)
  end
end
