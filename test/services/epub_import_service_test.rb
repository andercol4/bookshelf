require "test_helper"

class EpubImportServiceTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile

  test "fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    book = assert_difference -> { Book.count } => 1, -> { Author.count } => 1, -> { BookCopy.count } => 1 do
      EpubImportService.call(file)
    end

    assert_equal "Fellowship of the Ring", book.title
    assert_equal ["J.R.R. Tolkien"], book.authors.map(&:name)
    assert book.cover_image.attached?
    assert_equal "image/jpeg", book.cover_image.blob.content_type

    copy = book.book_copies.first
    assert copy.file.attached?
  end
end
