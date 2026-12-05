require "application_system_test_case"

class BookFilesTest < ApplicationSystemTestCase
  setup do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  test "picking a file under Add epub uploads it straight away, then an admin deletes it" do
    visit book_path(books(:two))

    attach_file "Add epub", file_fixture("sample.epub"), make_visible: true
    assert_text "File added."
    assert_link "Download Book"
    take_screenshot if ENV["SHOTS"]

    accept_confirm { click_on "Delete" }
    assert_text "File deleted."
    assert_text "No epub"
  end
end
