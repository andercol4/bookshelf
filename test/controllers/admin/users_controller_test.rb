require "test_helper"

class Admin::UsersControllerTest < ActionDispatch::IntegrationTest
  test "non-admins are redirected" do
    sign_in_as users(:reader)
    get admin_users_path
    assert_redirected_to root_path

    patch admin_user_path(users(:one)), params: { change: "demote" }
    assert_redirected_to root_path
    assert users(:one).reload.admin?
  end

  test "index lists users with last sign-in and status" do
    users(:reader).update!(last_signed_in_at: 3.days.ago, revoked_at: Time.zone.local(2026, 12, 2))
    User.create!(email_address: "new@example.com", password: "password")
    sign_in_as users(:one)
    get admin_users_path

    assert_response :success
    assert_select "td", text: users(:reader).email_address
    assert_select "td", text: /Revoked on Dec 2, 2026/
    assert_select "td", text: "3 days ago"
    assert_select "td", text: "Never" # new@ has never signed in
  end

  test "promote and demote" do
    sign_in_as users(:one)
    patch admin_user_path(users(:reader)), params: { change: "promote" }
    assert_redirected_to admin_users_path
    assert users(:reader).reload.admin?

    patch admin_user_path(users(:reader)), params: { change: "demote" }
    assert_not users(:reader).reload.admin?
  end

  test "revoke and restore" do
    sign_in_as users(:one)
    patch admin_user_path(users(:reader)), params: { change: "revoke" }
    assert users(:reader).reload.revoked?

    patch admin_user_path(users(:reader)), params: { change: "restore" }
    assert_not users(:reader).reload.revoked?
  end

  test "admins cannot change themselves" do
    sign_in_as users(:one)
    patch admin_user_path(users(:one)), params: { change: "demote" }
    assert_redirected_to admin_users_path
    assert_equal "You can't change your own account.", flash[:alert]
    assert users(:one).reload.admin?

    get admin_users_path
    assert_select "form[action=?]", admin_user_path(users(:one)), count: 0
  end

  test "unknown change is refused" do
    sign_in_as users(:one)
    patch admin_user_path(users(:reader)), params: { change: "delete" }
    assert_redirected_to admin_users_path
    assert_equal "Unknown change.", flash[:alert]
  end

  test "navbar shows the Users link to admins only" do
    sign_in_as users(:one)
    get books_path
    assert_select "header nav a[href=?]", admin_users_path, text: "Users", count: 2

    sign_in_as users(:reader)
    get books_path
    assert_select "a[href=?]", admin_users_path, count: 0
  end
end
