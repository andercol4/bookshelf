require "test_helper"

class EpubImportServiceTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile
  include ActiveJob::TestHelper

  test "fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    book = assert_difference ["Book.count", "Author.count", "BookCopy.count"], 1 do
      EpubImportService.call(file)
    end

    assert_equal "Fellowship of the Ring", book.title
    assert_equal ["J.R.R. Tolkien"], book.authors.map(&:name)
    assert book.cover_image.attached?
    assert_equal "image/jpeg", book.cover_image.blob.content_type

    copy = book.book_copies.first
    assert copy.file.attached?
    assert_equal "ereader", copy.book_format
  end

  test "reuses an existing book with a matching title instead of creating a new one" do
    existing = Book.create!(title: "Fellowship of the Ring",
                            authors: [Author.create!(first_name: "J.R.R.", last_name: "Tolkien")])
    existing.book_copies.create!(book_format: :physical)
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    book = assert_no_difference -> { Book.count } do
      assert_difference -> { BookCopy.count } => 1 do
        EpubImportService.call(file)
      end
    end

    assert_equal existing.id, book.id
    assert_equal 2, book.book_copies.count
  end

  test "uploading the same epub twice adds nothing the second time" do
    first = EpubImportService.call(fixture_file_upload("sample.epub", "application/epub+zip"))

    counts = ["Book.count", "Author.count", "BookAuthor.count", "BookCopy.count"]
    second = assert_no_difference counts do
      EpubImportService.call(fixture_file_upload("sample.epub", "application/epub+zip"))
    end

    assert_equal first, second
    assert_not second.book_copies.last.persisted?
  end

  test "reuses the book with the EPUB's ISBN even when its title was changed" do
    existing = Book.create!(title: "LOTR 1", isbn: "9780261102354", authors: [authors(:one)])

    book = assert_no_difference -> { Book.count } do
      EpubImportService.call(fixture_file_upload("sample_isbn.epub", "application/epub+zip"))
    end

    assert_equal existing, book
    assert_equal "LOTR 1", book.reload.title
  end

  test "stores the ISBN from the EPUB's identifiers" do
    book = EpubImportService.call(fixture_file_upload("sample_isbn.epub", "application/epub+zip"))

    assert_equal "9780261102354", book.reload.isbn
  end

  test "leaves the ISBN blank when the EPUB has none" do
    book = EpubImportService.call(fixture_file_upload("sample.epub", "application/epub+zip"))

    assert_nil book.reload.isbn
  end

  test "into a given book: adds the copy there and keeps an existing cover" do
    book = books(:two)
    book.cover_image.attach(io: StringIO.new("old"), filename: "old.png", content_type: "image/png")

    EpubImportService.call(fixture_file_upload("sample.epub", "application/epub+zip"), book:)

    assert_equal "old.png", book.reload.cover_image.filename.to_s
    assert book.book_copies.last.ereader?
  end

  test "adds the file's cover to a given book that has none" do
    book = books(:two)

    EpubImportService.call(fixture_file_upload("sample.epub", "application/epub+zip"), book:)

    assert_equal "image/jpeg", book.reload.cover_image.blob.content_type
  end

  test "queues a metadata lookup for the imported book" do
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    book = EpubImportService.call(file)

    assert_enqueued_with(job: FetchBookMetadataJob, args: [book])
  end
end
