# Headless policy for admin-only areas (record is the :admin symbol).
class AdminPolicy < ApplicationPolicy
  def access?
    user&.admin?
  end
end
