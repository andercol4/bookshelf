# == Schema Information
#
# Table name: book_copies
#
#  id          :bigint           not null, primary key
#  book_id     :bigint           not null
#  book_format :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
require "test_helper"

class BookCopyTest < ActiveSupport::TestCase
  test "a book holds one epub and one audiobook, but any number of physical copies" do
    book = books(:one) # fixtures give it an ereader and an audiobook copy

    %i(ereader audiobook).each do |format|
      copy = book.book_copies.new(book_format: format)
      assert_not copy.valid?
      assert_includes copy.errors[:book_format], "already has a file for this book"
    end
    2.times { book.book_copies.create!(book_format: :physical) }
  end
end
