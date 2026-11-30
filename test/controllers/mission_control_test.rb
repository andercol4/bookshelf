require "test_helper"

class MissionControlTest < ActionDispatch::IntegrationTest
  # Literal paths: after a request into the engine, route helpers pick up its /jobs prefix.
  test "redirects unauthenticated users to sign in" do
    get "/jobs"
    assert_redirected_to "/session/new"
  end

  test "redirects non-admins to root" do
    users(:one).update!(admin: false)
    sign_in_as users(:one)
    get "/jobs"
    assert_redirected_to "/"
  end

  test "lets admins in" do
    sign_in_as users(:one)
    get "/jobs"
    assert_response :success
  end
end
