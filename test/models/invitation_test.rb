require "test_helper"

class InvitationTest < ActiveSupport::TestCase
  def valid_invitation
    Invitation.new(email_address: "new@example.com", invited_by: users(:one))
  end

  test "pending? is true for unused, unexpired invitation" do
    inv = valid_invitation
    inv.save!
    assert inv.pending?
  end

  test "pending? is false when accepted_at is set" do
    inv = valid_invitation
    inv.save!
    inv.update!(accepted_at: Time.current)
    assert_not inv.pending?
  end

  test "pending? is false when expired" do
    inv = valid_invitation
    inv.save!
    inv.update!(expires_at: 1.second.ago)
    assert_not inv.pending?
  end

  test "generates a token on create" do
    inv = valid_invitation
    inv.save!
    assert_not_nil inv.token
    assert inv.token.length > 20
  end

  test "sets expires_at to 7 days from creation" do
    freeze_time do
      inv = valid_invitation
      inv.save!
      assert_in_delta 7.days.from_now, inv.expires_at, 1.second
    end
  end

  test "is invalid without email_address" do
    inv = Invitation.new(invited_by: users(:one))
    assert_not inv.valid?
    assert_includes inv.errors[:email_address], "can't be blank"
  end

  test "is invalid with malformed email_address" do
    inv = Invitation.new(email_address: "not-an-email", invited_by: users(:one))
    assert_not inv.valid?
    assert inv.errors[:email_address].any?
  end

  test "tokens are unique across invitations" do
    inv1 = valid_invitation
    inv1.save!
    inv2 = Invitation.new(email_address: "other@example.com", invited_by: users(:one))
    inv2.save!
    assert_not_equal inv1.token, inv2.token
  end
end
