# Base for admin-only tools; Mission Control inherits from it (see config/application.rb).
class AdminController < ApplicationController
  before_action :require_admin

  private

  def require_admin
    redirect_to main_app.root_path, alert: "Not authorized." unless Current.user&.admin?
  end
end
