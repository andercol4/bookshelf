class ApplicationController < ActionController::Base
  include Authentication
  include Pundit::Authorization

  # main_app so this also works inside mounted engines (Mission Control).
  rescue_from Pundit::NotAuthorizedError do
    redirect_to main_app.root_path, alert: "Not authorized."
  end

  private

  def pundit_user
    Current.user
  end
end
