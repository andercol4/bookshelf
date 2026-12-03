require "application_system_test_case"

class NavigationTest < ApplicationSystemTestCase
  setup do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  teardown { page.current_window.resize_to(1400, 1400) }

  test "wide screens show the top menu without a hamburger" do
    assert_no_selector "[aria-label='Open menu']"
    within("header nav") { click_on "Authors" }
    assert_current_path authors_path
  end

  test "narrow screens open the menu from the hamburger" do
    page.current_window.resize_to(500, 900)
    assert_no_link "Authors"

    find("[aria-label='Open menu']").click
    within("dialog[open]") { click_on "Authors" }
    assert_current_path authors_path

    find("[aria-label='Open menu']").click
    find("dialog[open]").send_keys(:escape)
    assert_no_selector "dialog[open]"
  end

  test "theme toggle cycles system, light, dark and remembers the choice" do
    assert_selector "html[data-theme='system']", visible: :all
    click_on "Theme: System"
    assert_selector "html[data-theme='light']", visible: :all
    click_on "Theme: Light"
    assert_selector "html[data-theme='dark']", visible: :all

    visit authors_path
    assert_button "Theme: Dark"
    assert_selector "html[data-theme='dark']", visible: :all
  end
end
