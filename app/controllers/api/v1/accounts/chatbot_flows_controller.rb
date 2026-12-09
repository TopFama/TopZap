class Api::V1::Accounts::ChatbotFlowsController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_chatbot_flow, except: [:index, :create]

  def index
    @chatbot_flows = Current.account.chatbot_flows.includes(:inbox).order(:name)
  end

  def show; end

  def create
    @chatbot_flow = Current.account.chatbot_flows.create!(permitted_params)
  end

  def update
    @chatbot_flow.update!(permitted_params)
  end

  def destroy
    @chatbot_flow.destroy!
    head :ok
  end

  def publish
    @chatbot_flow.publish!(Current.user)
    render :show
  end

  def pause
    @chatbot_flow.paused!
    render :show
  end

  private

  def fetch_chatbot_flow
    @chatbot_flow = Current.account.chatbot_flows.find(params[:id])
  end

  def permitted_params
    params.require(:chatbot_flow).permit(:name, :description, :inbox_id, graph: {}, settings: {}).tap do |flow_params|
      flow_params[:graph] = params[:chatbot_flow][:graph].to_unsafe_h if params[:chatbot_flow].key?(:graph)
    end
  end
end
