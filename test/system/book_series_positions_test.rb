require "application_system_test_case"

class BookSeriesPositionsTest < ApplicationSystemTestCase
  setup do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  test "adding a book to a series and changing its position in a modal" do
    visit book_path(books(:one))

    click_on "Add to series"
    within "dialog[open]" do
      fill_in "Series", with: "Earthsea"
      fill_in "Position in series", with: "2.5"
      click_on "Save"
    end

    assert_no_selector "dialog"
    within "#book_series_positions" do
      assert_text "Earthsea #2.5"
      within("li", text: "Earthsea") { click_on "Change position" }
    end

    within "dialog[open]" do
      assert_text "Series: Earthsea"
      fill_in "Position in series", with: "1"
      click_on "Save"
    end

    assert_no_selector "dialog"
    assert_text "Earthsea #1"

    within("#book_series_positions li", text: "Earthsea") do
      assert_selector "button[aria-label='Remove from Earthsea']"
      accept_confirm { click_on "Remove" }
    end
    within("#book_series_positions") { assert_no_text "Earthsea" }
  end

  test "cancel closes the modal and it can be reopened" do
    visit book_path(books(:one))

    click_on "Add to series"
    within("dialog[open]") { click_on "Cancel" }
    assert_no_selector "dialog"

    click_on "Add to series"
    assert_selector "dialog[open]"
  end
end
