class InvitationMailer < ApplicationMailer
  def invite(invitation)
    @invitation = invitation
    mail(to: invitation.email_address, subject: "You've been invited to Bookshelf")
  end
end
