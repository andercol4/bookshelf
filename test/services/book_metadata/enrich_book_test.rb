require "test_helper"

class BookMetadata::EnrichBookTest < ActiveSupport::TestCase
  class FakeLookup
    attr_reader :query

    def initialize(result)
      @result = result
    end

    def call(**query)
      @query = query
      @result
    end
  end

  setup do
    @author = Author.create!(first_name: "J.R.R.", last_name: "Tolkien")
    @book = Book.create!(title: "The Hobbit", isbn: "9780261102217", authors: [@author])
    @result = BookMetadata::Result.new(
      source: "fake",
      title: "The Hobbit",
      description: "In a hole in the ground there lived a hobbit.",
      publisher: "George Allen & Unwin",
      source_url: "https://openlibrary.org/works/OL27482W"
    )
  end

  test "looks the book up by ISBN, title and first author" do
    lookup = FakeLookup.new(nil)

    BookMetadata::EnrichBook.call(@book, lookup:)

    expected = { isbn: "9780261102217", title: "The Hobbit", author: "J.R.R. Tolkien" }
    assert_equal expected, lookup.query
  end

  test "fills blank description, link and publication" do
    BookMetadata::EnrichBook.call(@book, lookup: FakeLookup.new(@result))

    @book.reload
    assert_equal "In a hole in the ground there lived a hobbit.", @book.description
    assert_equal "https://openlibrary.org/works/OL27482W", @book.link
    assert_equal "George Allen & Unwin", @book.publication.name
  end

  test "reuses an existing publication with the same name" do
    existing = Publication.create!(name: "George Allen & Unwin")

    assert_no_difference -> { Publication.count } do
      BookMetadata::EnrichBook.call(@book, lookup: FakeLookup.new(@result))
    end
    assert_equal existing, @book.reload.publication
  end

  test "never overwrites fields that are already set" do
    publication = Publication.create!(name: "HarperCollins")
    @book.update!(description: "My own notes", link: "https://example.com/hobbit", publication:)

    BookMetadata::EnrichBook.call(@book, lookup: FakeLookup.new(@result))

    @book.reload
    assert_equal "My own notes", @book.description
    assert_equal "https://example.com/hobbit", @book.link
    assert_equal publication, @book.publication
  end

  test "returns nil and leaves the book alone when nothing matched" do
    assert_nil BookMetadata::EnrichBook.call(@book, lookup: FakeLookup.new(nil))
    assert_nil @book.reload.description
  end
end
