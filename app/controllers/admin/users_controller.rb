class Admin::UsersController < AdminController
  def index
    @users = User.order(:email_address)
  end

  def update
    user = User.find(params[:id])
    # Never touching your own row also guarantees at least one admin remains.
    if user == Current.user
      return redirect_to admin_users_path, alert: "You can't change your own account."
    end

    case params[:change]
    when "promote" then user.update!(admin: true)
    when "demote" then user.update!(admin: false)
    when "revoke" then user.revoke!
    when "restore" then user.restore!
    else return redirect_to admin_users_path, alert: "Unknown change."
    end

    redirect_to admin_users_path, notice: "Updated #{user.email_address}."
  end
end
