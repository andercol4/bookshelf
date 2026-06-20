require "test_helper"

class BooksControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in users(:one)
  end

  test "import with an epub file fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    assert_difference -> { Book.count } => 1, -> { Author.count } => 1, -> { BookCopy.count } => 1 do
      post import_books_path, params: { file: file }
    end

    book = Book.order(:created_at).last
    assert_equal "Fellowship of the Ring", book.title
    assert_equal ["J.R.R. Tolkien"], book.authors.map(&:name)
    assert book.cover_image.attached?
    assert_equal "image/jpeg", book.cover_image.blob.content_type

    copy = book.book_copies.first
    assert copy.file.attached?
  end

  test "import with an m4b file fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.m4b", "audio/x-m4b")

    assert_difference -> { Book.count } => 1, -> { Author.count } => 1, -> { BookCopy.count } => 1 do
      post import_books_path, params: { file: file }
    end

    book = Book.order(:created_at).last
    assert_equal "The Hobbit", book.title
    assert_equal ["J.R.R. Tolkien"], book.authors.map(&:name)
    assert book.cover_image.attached?
    assert_equal "image/jpeg", book.cover_image.blob.content_type

    copy = book.book_copies.first
    assert_equal "audiobook", copy.book_format
    assert copy.file.attached?
  end

  test "import with an m4b file falls back to the album artist when artist is blank" do
    file = fixture_file_upload("sample_album_artist.m4b", "audio/x-m4b")

    post import_books_path, params: { file: file }

    book = Book.order(:created_at).last
    assert_equal "The Silmarillion", book.title
    assert_equal ["Christopher Tolkien"], book.authors.map(&:name)
  end

  test "import with an m4a file is routed to the mp4 importer" do
    file = fixture_file_upload("sample.m4a", "audio/mp4")

    assert_difference -> { Book.count } => 1 do
      post import_books_path, params: { file: file }
    end

    book = Book.order(:created_at).last
    assert_equal "The Hobbit", book.title
    assert_equal "audiobook", book.book_copies.first.book_format
  end

  test "import with an mp4 file is routed to the mp4 importer" do
    file = fixture_file_upload("sample.mp4", "video/mp4")

    assert_difference -> { Book.count } => 1 do
      post import_books_path, params: { file: file }
    end

    book = Book.order(:created_at).last
    assert_equal "The Hobbit", book.title
    assert_equal "audiobook", book.book_copies.first.book_format
  end

  test "import with an unsupported file type does not create a book" do
    file = fixture_file_upload("sample.txt", "text/plain")

    assert_no_difference -> { Book.count } do
      post import_books_path, params: { file: file }
    end

    assert_equal "Unsupported file type: txt", flash.alert
  end
end
