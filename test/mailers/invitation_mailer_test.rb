require "test_helper"

class InvitationMailerTest < ActionMailer::TestCase
  setup do
    @invitation = Invitation.create!(
      email_address: "invitee@example.com",
      invited_by: users(:one)
    )
  end

  test "invite sends to the invitee email" do
    mail = InvitationMailer.invite(@invitation)
    assert_equal ["invitee@example.com"], mail.to
  end

  test "invite subject mentions bookshelf" do
    mail = InvitationMailer.invite(@invitation)
    assert_match(/bookshelf/i, mail.subject)
  end

  test "invite body includes the invitation token" do
    mail = InvitationMailer.invite(@invitation)
    assert_match @invitation.token, mail.body.encoded
  end
end
