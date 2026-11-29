require "test_helper"

class AuthorsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
  end

  test "should get index" do
    get authors_url
    assert_response :success
  end

  test "should get new" do
    get new_author_url
    assert_response :success
  end

  test "should get edit" do
    get edit_author_url(authors(:one))
    assert_response :success
  end
end
