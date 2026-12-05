require "application_system_test_case"

class NavigationTest < ApplicationSystemTestCase
  setup do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  teardown do
    page.current_window.resize_to(1400, 1400)
    # The browser is reused across tests, so undo any color-scheme emulation.
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia", features: [])
  end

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

  test "theme toggle switches light and dark and remembers the choice" do
    emulate_color_scheme "light"
    visit authors_path
    assert_selector "html[data-theme='light']", visible: :all
    assert_selector "[role=switch][aria-checked=false]", text: "Dark mode"
    click_on "Dark mode"
    assert_selector "html[data-theme='dark']", visible: :all

    visit books_path
    assert_selector "html[data-theme='dark']", visible: :all
    assert_selector "[role=switch][aria-checked=true]", text: "Dark mode"
    click_on "Dark mode"
    assert_selector "html[data-theme='light']", visible: :all
  end

  test "narrow screens move the theme switch into the menu and keep both switches in sync" do
    emulate_color_scheme "light"
    page.current_window.resize_to(500, 900)
    visit authors_path
    within("header") { assert_no_selector "[role=switch]" }

    find("[aria-label='Open menu']").click
    within("dialog[open]") { click_on "Dark mode" }
    assert_selector "html[data-theme='dark']", visible: :all
    find("dialog[open]").send_keys(:escape)

    # The top-bar switch (a direct child of header, unlike the drawer's)
    # must reflect the drawer toggle.
    page.current_window.resize_to(1400, 1400)
    assert_selector "header > [role=switch][aria-checked=true]", text: "Dark mode"
  end

  test "theme starts dark when the OS prefers dark" do
    emulate_color_scheme "dark"
    visit authors_path
    assert_selector "[role=switch][aria-checked=true]", text: "Dark mode"
    assert_selector "html[data-theme='dark']", visible: :all
  end

  private

  # Pins the OS preference so the tests don't depend on the machine's light/dark setting.
  def emulate_color_scheme(value)
    page.driver.browser.execute_cdp("Emulation.setEmulatedMedia",
                                    features: [{ name: "prefers-color-scheme", value: value }])
  end
end
