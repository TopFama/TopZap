class Api::V1::Accounts::ChatbotDataTablesController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_chatbot_data_table, except: [:index, :create]

  def index
    @chatbot_data_tables = Current.account.chatbot_data_tables.order(:name)
  end

  def show; end

  def create
    @chatbot_data_table = Current.account.chatbot_data_tables.create!(permitted_params)
  end

  def update
    @chatbot_data_table.update!(permitted_params)
  end

  def destroy
    @chatbot_data_table.destroy!
    head :ok
  end

  private

  def fetch_chatbot_data_table
    @chatbot_data_table = Current.account.chatbot_data_tables.find(params[:id])
  end

  def permitted_params
    params.require(:chatbot_data_table).permit(:name, columns: [], rows: {}).tap do |table_params|
      table_params[:rows] = params[:chatbot_data_table][:rows].map(&:to_unsafe_h) if params[:chatbot_data_table].key?(:rows)
    end
  end
end
