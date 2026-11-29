require "test_helper"

class BookMetadata::LookupTest < ActiveSupport::TestCase
  # A stand-in provider: answers from canned hashes and records every call.
  class FakeProvider
    attr_reader :calls

    def initialize(by_isbn: {}, by_title: {}, unavailable: false)
      @by_isbn = by_isbn
      @by_title = by_title
      @unavailable = unavailable
      @calls = []
    end

    def find_by_isbn(isbn)
      @calls << [:isbn, isbn]
      raise BookMetadata::Unavailable, "down" if @unavailable

      @by_isbn[isbn]
    end

    def search(query)
      @calls << [:search, query.title, query.author]
      raise BookMetadata::Unavailable, "down" if @unavailable

      @by_title[query.title]
    end
  end

  def result(title)
    BookMetadata::Result.new(source: "fake", title:)
  end

  test "returns the ISBN match without searching by title" do
    provider = FakeProvider.new(by_isbn: { "9780261102354" => result("By ISBN") },
                                by_title: { "X" => result("By title") })

    lookup = BookMetadata::Lookup.new(providers: [provider])
    found = lookup.call(isbn: "978-0-261-10235-4", title: "X")

    assert_equal "By ISBN", found.title
    assert_equal [[:isbn, "9780261102354"]], provider.calls
  end

  test "tries every provider by ISBN before any title search" do
    first = FakeProvider.new(by_title: { "X" => result("first by title") })
    second = FakeProvider.new(by_isbn: { "9780261102354" => result("second by ISBN") })

    lookup = BookMetadata::Lookup.new(providers: [first, second])
    found = lookup.call(isbn: "9780261102354", title: "X")

    assert_equal "second by ISBN", found.title
    assert_equal [[:isbn, "9780261102354"]], first.calls
  end

  test "falls back to title and author search" do
    provider = FakeProvider.new(by_title: { "The Hobbit" => result("The Hobbit") })

    lookup = BookMetadata::Lookup.new(providers: [provider])
    found = lookup.call(isbn: "not-an-isbn", title: "The Hobbit (Unabridged)",
                        author: "Tolkien, J.R.R.")

    assert_equal "The Hobbit", found.title
    assert_equal [[:search, "The Hobbit", "J.R.R. Tolkien"]], provider.calls,
"query is cleaned before searching"
  end

  test "returns nil when nothing matches" do
    assert_nil BookMetadata::Lookup.new(providers: [FakeProvider.new]).call(title: "Nope")
  end

  test "returns nil without calling providers when there is nothing to look up" do
    provider = FakeProvider.new

    assert_nil BookMetadata::Lookup.new(providers: [provider]).call(title: " ")
    assert_empty provider.calls
  end

  test "uses another provider's result when one is unavailable" do
    down = FakeProvider.new(unavailable: true)
    up = FakeProvider.new(by_title: { "X" => result("from up") })

    assert_equal "from up", BookMetadata::Lookup.new(providers: [down, up]).call(title: "X").title
  end

  test "raises Unavailable when nothing matched and a provider was down" do
    providers = [FakeProvider.new(unavailable: true), FakeProvider.new]

    assert_raises(BookMetadata::Unavailable) do
      BookMetadata::Lookup.new(providers:).call(title: "X")
    end
  end
end
