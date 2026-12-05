require "application_system_test_case"

class BookFilesTest < ApplicationSystemTestCase
  setup do
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  test "Add epub opens the import form in a modal; uploading adds the file; admin deletes it" do
    visit book_path(books(:two))

    click_on "Add epub"
    within "dialog[open]" do
      assert_text "Add epub"
      attach_file file_fixture("sample.epub") # the modal's only file field
      click_on "Upload"
    end

    assert_text "File added."
    assert_no_selector "dialog"
    assert_link "Download Book"

    accept_confirm { click_on "Delete" }
    assert_text "File deleted."
    assert_text "No epub"
  end

  test "cancel closes the upload modal" do
    visit book_path(books(:two))

    click_on "Add audiobook"
    within("dialog[open]") { click_on "Cancel" }
    assert_no_selector "dialog"
  end
end
