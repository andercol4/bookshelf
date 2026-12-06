require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }

  test "new" do
    get new_session_path
    assert_response :success
  end

  test "nav actions are hidden when not signed in" do
    get new_session_path

    assert_select "form[action='#{import_books_path}']", count: 0
    assert_select "a[href='#{authors_path}']", text: "Authors", count: 0
  end

  test "nav actions are shown when signed in" do
    sign_in_as(@user)
    get books_path

    assert_select "form[action='#{import_books_path}']"
    assert_select "a[href='#{authors_path}']", text: "Authors"
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to root_path
    assert cookies[:session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:session_id]
  end

  test "create refuses a revoked user" do
    @user.revoke!
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to new_session_path
    assert_equal "Try another email address or password.", flash[:alert]
    assert_nil cookies[:session_id]
  end

  test "create stamps last_signed_in_at" do
    freeze_time do
      post session_path, params: { email_address: @user.email_address, password: "password" }
      assert_equal Time.current, @user.reload.last_signed_in_at
    end
  end

  test "any signed-in request updates last_signed_in_at" do
    sign_in_as(@user)
    freeze_time do
      get books_path
      assert_equal Time.current, @user.reload.last_signed_in_at
    end
  end

  test "requests within a minute of the last stamp don't rewrite it" do
    sign_in_as(@user)
    @user.update_column(:last_signed_in_at, 30.seconds.ago)

    assert_no_changes -> { @user.reload.last_signed_in_at } do
      get books_path
    end
  end

  test "a revoked user's existing cookie stops working" do
    sign_in_as(@user)
    @user.update_column(:revoked_at, Time.current) # skip revoke! so the session row survives

    get books_path
    assert_redirected_to new_session_path
  end

  test "destroy" do
    sign_in_as(User.take)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:session_id]
  end
end
