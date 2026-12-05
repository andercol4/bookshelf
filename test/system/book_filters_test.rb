require "application_system_test_case"

class BookFiltersTest < ApplicationSystemTestCase
  setup do
    books(:one).update!(title: "The Hobbit")
    books(:two).update!(title: "Dune")
    visit new_session_path
    fill_in "email_address", with: users(:one).email_address
    fill_in "password", with: "password"
    click_on "Log in"
    assert_no_current_path new_session_path
  end

  test "filters narrow the list in place" do
    select "Title", from: "by"
    fill_in "q", with: "hobbit"
    click_on "Apply filters"

    assert_no_link "Dune"
    assert_link "The Hobbit"
    assert_current_path books_path(by: "title", q: "hobbit")
    assert_field "q", with: "hobbit"
  end
end
