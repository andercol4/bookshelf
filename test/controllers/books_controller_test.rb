require "test_helper"

class BooksControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
  end

  test "index links each book's title and cover to its show page outside the BookList frame" do
    get books_path

    assert_response :success
    assert_select "a[href=?][data-turbo-frame=_top]", book_path(books(:one)), count: 2
    assert_no_match "Download Epub", response.body
  end

  test "index shows a download button per format with a file, and a red placeholder when missing" do
    # Fixture book :one has an ereader and an audiobook copy; :two has none.
    books(:one).book_copies.each do |copy|
      copy.file.attach(io: StringIO.new("x"), filename: "#{copy.book_format}.bin")
    end

    get books_path

    %w(ereader audiobook).each do |format|
      copy = books(:one).book_copies.find { |c| c.book_format == format }
      assert_select "a[href=?]", rails_blob_path(copy.file, disposition: "attachment")
    end
    assert_select "a", text: "Download Book", count: 1
    assert_select "a", text: "Download Audio", count: 1
    assert_select "span.text-red-600", text: "No epub", count: 1
    assert_select "span.text-red-600", text: "No audiobook", count: 1
  end

  test "index searches titles by default and authors when asked" do
    books(:one).update!(title: "The Hobbit")
    authors(:one).update!(first_name: "J.R.R.", last_name: "Tolkien")

    get books_path(q: "hobb")
    assert_select "a[href=?]", book_path(books(:one))
    assert_select "a[href=?]", book_path(books(:two)), count: 0

    get books_path(q: "r. tolk", by: "author")
    assert_select "a[href=?]", book_path(books(:one))
    assert_select "a[href=?]", book_path(books(:two)), count: 0
    assert_select "h3", text: "J.R.R. Tolkien"
  end

  test "index filters to books with a file in every checked format" do
    # :one has an ereader and an audiobook copy; only the ereader gets a file.
    books(:one).book_copies.find_by(book_format: :ereader).file.attach(io: StringIO.new("x"),
                                                                       filename: "b.epub")

    get books_path(formats: ["ereader"])
    assert_select "a[href=?]", book_path(books(:one))
    assert_select "a[href=?]", book_path(books(:two)), count: 0

    get books_path(formats: ["ereader", "audiobook"])
    assert_select "a[href=?]", book_path(books(:one)), count: 0
    assert_select "p", text: "No books match these filters."
  end

  test "import with an epub file fills title, author and cover image from metadata" do
    file = fixture_file_upload("sample.epub", "application/epub+zip")

    assert_difference ["Book.count", "Author.count", "BookCopy.count"], 1 do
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

    assert_difference ["Book.count", "Author.count", "BookCopy.count"], 1 do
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

  test "import of a format the book already has keeps the old file and says so" do
    upload = -> { fixture_file_upload("sample.epub", "application/epub+zip") }
    post import_books_path, params: { file: upload.call }, as: :turbo_stream

    assert_no_difference ["Book.count", "BookCopy.count"] do
      post import_books_path, params: { file: upload.call }, as: :turbo_stream
    end

    assert_includes response.body, "already has a file for this book"
  end

  test "import with an unsupported file type does not create a book" do
    file = fixture_file_upload("sample.txt", "text/plain")

    assert_no_difference -> { Book.count } do
      post import_books_path, params: { file: file }
    end

    assert_equal "Unsupported file type: txt", flash.alert
  end
end
