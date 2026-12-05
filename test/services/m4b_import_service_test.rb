require "test_helper"

class M4bImportServiceTest < ActiveSupport::TestCase
  include ActionDispatch::TestProcess::FixtureFile
  include ActiveJob::TestHelper

  test "fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.m4b", "audio/x-m4b")

    book = assert_difference ["Book.count", "Author.count", "BookCopy.count"], 1 do
      M4bImportService.call(file)
    end

    assert_equal "The Hobbit", book.title
    assert_equal ["J.R.R. Tolkien"], book.authors.map(&:name)
    assert book.cover_image.attached?
    assert_equal "image/jpeg", book.cover_image.blob.content_type

    copy = book.book_copies.first
    assert_equal "audiobook", copy.book_format
    assert copy.file.attached?
  end

  test "into a given book: adds the copy there and keeps an existing cover" do
    book = books(:two)
    book.cover_image.attach(io: StringIO.new("old"), filename: "old.png", content_type: "image/png")

    M4bImportService.call(fixture_file_upload("sample.m4b", "audio/x-m4b"), book:)

    assert_equal "old.png", book.reload.cover_image.filename.to_s
    assert book.book_copies.last.audiobook?
  end

  test "falls back to the album artist when artist is blank" do
    file = fixture_file_upload("sample_album_artist.m4b", "audio/x-m4b")

    book = M4bImportService.call(file)

    assert_equal "The Silmarillion", book.title
    assert_equal ["Christopher Tolkien"], book.authors.map(&:name)
  end

  test "reuses an existing book with a matching title instead of creating a new one" do
    existing = Book.create!(title: "The Hobbit",
                            authors: [Author.create!(first_name: "J.R.R.", last_name: "Tolkien")])
    existing.book_copies.create!(book_format: :ereader)
    file = fixture_file_upload("sample.m4b", "audio/x-m4b")

    book = assert_no_difference -> { Book.count } do
      assert_difference -> { BookCopy.count } => 1 do
        M4bImportService.call(file)
      end
    end

    assert_equal existing.id, book.id
    assert_equal 2, book.book_copies.count
  end

  test "queues a metadata lookup for the imported book" do
    file = fixture_file_upload("sample.m4b", "audio/x-m4b")

    assert_enqueued_with(job: FetchBookMetadataJob) do
      M4bImportService.call(file)
    end
  end
end
