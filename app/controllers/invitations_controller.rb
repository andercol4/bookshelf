class InvitationsController < ApplicationController
  allow_unauthenticated_access only: [:show, :update]
  before_action :require_admin, only: [:new, :create]

  def new
    @invitation = Invitation.new
  end

  def create
    @invitation = Invitation.new(invitation_params.merge(invited_by: Current.user))
    if @invitation.save
      InvitationMailer.invite(@invitation).deliver_later
      redirect_to root_path, notice: "Invitation sent to #{@invitation.email_address}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @invitation = find_pending_invitation
    redirect_to root_path, alert: "Invalid or expired invitation." and return unless @invitation
    @user = User.new(email_address: @invitation.email_address)
  end

  def update
    @invitation = find_pending_invitation
    redirect_to root_path, alert: "Invalid or expired invitation." and return unless @invitation

    @user = User.new(
      email_address: @invitation.email_address,
      password: params[:password],
      password_confirmation: params[:password_confirmation]
    )

    if @user.save
      @invitation.update!(accepted_at: Time.current)
      start_new_session_for(@user)
      redirect_to root_path, notice: "Welcome! Your account has been created."
    else
      render :show, status: :unprocessable_entity
    end
  end

  private

  def invitation_params
    params.require(:invitation).permit(:email_address)
  end

  def find_pending_invitation
    invitation = Invitation.find_by(token: params[:token])
    invitation if invitation&.pending?
  end

  def require_admin
    redirect_to root_path, alert: "Not authorized." unless Current.user&.admin?
  end
end
