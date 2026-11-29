require "application_system_test_case"

class SessionResetTest < ApplicationSystemTestCase
  test "resetting the browser clears the login cookie and local storage" do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
    execute_script("localStorage.setItem('leftover', '1')")

    Capybara.reset_sessions!

    visit books_path
    assert_current_path new_session_path
    assert_nil evaluate_script("localStorage.getItem('leftover')")
  end
end
