class ChatbotDatabaseCredentialPolicy < ApplicationPolicy
  def index?
    @account_user.administrator?
  end

  def show?
    @account_user.administrator?
  end

  def create?
    @account_user.administrator?
  end

  def update?
    @account_user.administrator?
  end

  def destroy?
    @account_user.administrator?
  end

  def test?
    @account_user.administrator?
  end

  def run_query?
    @account_user.administrator?
  end
end
