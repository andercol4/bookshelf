require "test_helper"

class InvitationsControllerTest < ActionDispatch::IntegrationTest
  # Admin flows

  test "GET /invitations/new redirects unauthenticated users to sign in" do
    get new_invitation_path
    assert_redirected_to new_session_path
  end

  test "GET /invitations/new redirects non-admins to root" do
    users(:one).update!(admin: false)
    sign_in_as users(:one)
    get new_invitation_path
    assert_redirected_to root_path
  end

  test "GET /invitations/new renders form for admins" do
    sign_in_as users(:one)
    get new_invitation_path
    assert_response :success
  end

  test "navbar shows the Invite link to admins only" do
    sign_in_as users(:one)
    get books_path
    assert_select "header nav a[href=?]", new_invitation_path, text: "Invite", count: 2

    sign_in_as users(:reader)
    get books_path
    assert_select "a[href=?]", new_invitation_path, count: 0
  end

  test "POST /invitations creates invitation and redirects" do
    sign_in_as users(:one)
    assert_difference "Invitation.count", 1 do
      post invitations_path, params: { invitation: { email_address: "new@example.com" } }
    end
    assert_redirected_to root_path
  end

  test "POST /invitations enqueues invitation email" do
    sign_in_as users(:one)
    assert_enqueued_with(job: ActionMailer::MailDeliveryJob) do
      post invitations_path, params: { invitation: { email_address: "new@example.com" } }
    end
  end

  test "POST /invitations with invalid email re-renders form" do
    sign_in_as users(:one)
    assert_no_difference "Invitation.count" do
      post invitations_path, params: { invitation: { email_address: "not-an-email" } }
    end
    assert_response :unprocessable_entity
  end

  # Accept flows

  test "GET /invitations/:token shows accept form for pending invitation" do
    invitation = Invitation.create!(email_address: "inv@example.com", invited_by: users(:one))
    get invitation_path(invitation.token)
    assert_response :success
  end

  test "GET /invitations/:token redirects for invalid token" do
    get invitation_path("fake-token")
    assert_redirected_to root_path
  end

  test "GET /invitations/:token redirects for expired invitation" do
    invitation = Invitation.create!(email_address: "inv@example.com", invited_by: users(:one))
    invitation.update!(expires_at: 1.second.ago)
    get invitation_path(invitation.token)
    assert_redirected_to root_path
  end

  test "PATCH /invitations/:token creates user and marks invitation accepted" do
    invitation = Invitation.create!(email_address: "inv@example.com", invited_by: users(:one))
    assert_difference "User.count", 1 do
      patch invitation_path(invitation.token), params: {
        password: "securepass123",
        password_confirmation: "securepass123",
      }
    end
    assert_redirected_to root_path
    assert_not_nil invitation.reload.accepted_at
    assert_not_nil User.find_by(email_address: invitation.email_address).last_signed_in_at
  end

  test "PATCH /invitations/:token with mismatched passwords re-renders form" do
    invitation = Invitation.create!(email_address: "inv@example.com", invited_by: users(:one))
    assert_no_difference "User.count" do
      patch invitation_path(invitation.token), params: {
        password: "securepass123",
        password_confirmation: "different",
      }
    end
    assert_response :unprocessable_entity
  end
end
