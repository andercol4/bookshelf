require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "revoke! marks the user revoked and ends their sessions" do
    user = users(:reader)
    user.sessions.create!
    user.revoke!
    assert user.reload.revoked?
    assert_empty user.sessions
  end

  test "restore! clears revocation" do
    user = users(:reader)
    user.revoke!
    user.restore!
    assert_not user.reload.revoked?
  end
end
