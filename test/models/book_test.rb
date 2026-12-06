# == Schema Information
#
# Table name: books
#
#  id             :bigint           not null, primary key
#  title          :string
#  description    :text
#  link           :text
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  publication_id :bigint
#
require "test_helper"

class BookTest < ActiveSupport::TestCase
  test "books have validations" do
    book = Book.new
    assert_not book.save
    assert_includes book.errors.full_messages, "Authors is too short (minimum is 1)"
  end

  test "a book can't be saved with two unsaved epubs" do
    book = books(:two)
    book.assign_attributes(book_copies_attributes: [{ book_format: "ereader" }] * 2)

    assert_not book.save
    assert_includes book.errors.full_messages,
                    "Book copies can only include one epub and one audiobook"
  end

  test "for_import matches by ISBN first, then title, and never on a blank title" do
    by_isbn = Book.create!(title: "Renamed", isbn: "9780261102354", authors: [authors(:one)])
    by_title = Book.create!(title: "The Hobbit", authors: [authors(:one)])
    Book.create!(title: "", authors: [authors(:one)])

    assert_equal by_isbn, Book.for_import(title: "The Hobbit", isbn: "9780261102354")
    assert_equal by_title, Book.for_import(title: "The Hobbit", isbn: "9780000000002")
    assert Book.for_import(title: "").new_record?
  end
end
