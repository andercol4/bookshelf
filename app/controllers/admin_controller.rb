# Base for admin-only tools; Mission Control inherits from it (see config/application.rb).
class AdminController < ApplicationController
  before_action { authorize :admin, :access? }
end
