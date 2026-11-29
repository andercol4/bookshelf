require "test_helper"

class OpenLibrary::MetadataProviderTest < ActiveSupport::TestCase
  BASE = "https://openlibrary.org".freeze

  setup do
    @provider = OpenLibrary::MetadataProvider.new
  end

  def stub_json(path, body, query: nil)
    request = stub_request(:get, "#{BASE}#{path}")
    request = request.with(query: hash_including(query)) if query
    request.to_return(body: body.to_json, headers: { "Content-Type" => "application/json" })
  end

  test "maps an ISBN lookup from the edition, its work and its authors" do
    stub_json("/isbn/9780261102354.json", {
      key: "/books/OL7353617M",
      title: "The Fellowship of the Ring",
      publishers: ["HarperCollins"],
      publish_date: "1991",
      number_of_pages: 398,
      isbn_13: ["9780261102354"],
      isbn_10: ["0261102354"],
      series: ["The Lord of the Rings (1)"],
      covers: [-1, 8_474_036],
      authors: [{ key: "/authors/OL26320A" }],
      works: [{ key: "/works/OL27448W" }],
    })
    stub_json("/works/OL27448W.json", {
      key: "/works/OL27448W",
      title: "The Fellowship of the Ring",
      description: { type: "/type/text", value: "The first part of The Lord of the Rings." },
      subjects: ["Fantasy", "Middle Earth"],
    })
    stub_json("/authors/OL26320A.json", { name: "J.R.R. Tolkien" })

    result = @provider.find_by_isbn("9780261102354")

    assert_equal "open_library", result.source
    assert_equal "/works/OL27448W", result.source_id
    assert_equal "https://openlibrary.org/works/OL27448W", result.source_url
    assert_equal "The Fellowship of the Ring", result.title
    assert_equal ["J.R.R. Tolkien"], result.authors
    assert_equal "The first part of The Lord of the Rings.", result.description
    assert_equal "HarperCollins", result.publisher
    assert_equal "1991", result.published_date
    assert_equal 398, result.page_count
    assert_equal %w(9780261102354 0261102354), result.isbns
    assert_equal ["Fantasy", "Middle Earth"], result.subjects
    assert_equal "The Lord of the Rings (1)", result.series
    assert_equal "https://covers.openlibrary.org/b/id/8474036-L.jpg", result.cover_url
  end

  test "returns nil when Open Library has no edition for the ISBN" do
    stub_request(:get, "#{BASE}/isbn/9780000000002.json").to_return(status: 404)

    assert_nil @provider.find_by_isbn("9780000000002")
  end

  def query(title, author: nil)
    BookMetadata::TitleQuery.new(title:, author:)
  end

  test "picks the matching search result and fetches its work" do
    stub_json("/search.json", {
      docs: [
        { key: "/works/OL1W", title: "The Hobbit Companion", author_name: ["David Day"] },
        {
          key: "/works/OL27482W", title: "The Hobbit", author_name: ["J. R. R. Tolkien"],
          publisher: ["George Allen & Unwin"], first_publish_year: 1937,
          number_of_pages_median: 310,
          cover_i: 14_627_509, subject: ["Fiction"],
        },
      ],
    }, query: { "title" => "The Hobbit", "author" => "J.R.R. Tolkien" })
    stub_json("/works/OL27482W.json",
{ description: "In a hole in the ground there lived a hobbit." })

    result = @provider.search(query("The Hobbit", author: "J.R.R. Tolkien"))

    assert_equal "/works/OL27482W", result.source_id
    assert_equal "In a hole in the ground there lived a hobbit.", result.description
    assert_nil result.publisher, "a work's publisher list spans editions, so search reports none"
    assert_equal "1937", result.published_date
    assert_equal 310, result.page_count
    assert_equal ["Fiction"], result.subjects
    assert_empty result.isbns
    assert_equal "https://covers.openlibrary.org/b/id/14627509-L.jpg", result.cover_url
  end

  test "returns nil when no search result matches" do
    other = { key: "/works/OL1W", title: "Something Else", author_name: ["A. Person"] }
    stub_json("/search.json", { docs: [other] }, query: { "title" => "The Hobbit" })

    assert_nil @provider.search(query("The Hobbit"))
  end

  test "prefers an exact title over an earlier, looser match" do
    stub_json("/search.json", {
      docs: [
        { key: "/works/OL1W", title: "Mistborn", author_name: ["Brandon Sanderson"] },
        {
          key: "/works/OL2W", title: "Mistborn", subtitle: "The Final Empire",
          author_name: ["Brandon Sanderson"],
        },
      ],
    }, query: { "title" => "Mistborn: The Final Empire" })
    stub_json("/works/OL2W.json", {})

    result = @provider.search(query("Mistborn: The Final Empire", author: "Brandon Sanderson"))
    assert_equal "/works/OL2W", result.source_id
  end

  test "falls back to the main title when the full title finds nothing" do
    stub_json("/search.json", { docs: [] }, query: { "title" => "Mistborn: The Final Empire" })
    stub_json("/search.json", {
      docs: [{ key: "/works/OL1W", title: "Mistborn", author_name: ["Brandon Sanderson"] }],
    }, query: { "title" => "Mistborn" })
    stub_json("/works/OL1W.json", {})

    result = @provider.search(query("Mistborn: The Final Empire", author: "Brandon Sanderson"))
    assert_equal "/works/OL1W", result.source_id
  end

  test "searches with the cleaned title" do
    search = stub_json("/search.json", { docs: [] },
query: { "title" => "Project Hail Mary", "author" => "Andy Weir" })

    assert_nil @provider.search(query("Project Hail Mary: A Novel", author: "Andy Weir"))
    assert_requested search
  end

  test "reports API failures as BookMetadata::Unavailable" do
    stub_request(:get, "#{BASE}/isbn/9780261102354.json").to_return(status: 500)
    stub_request(:get, %r{#{BASE}/search\.json}).to_return(status: 429)

    assert_raises(BookMetadata::Unavailable) { @provider.find_by_isbn("9780261102354") }
    assert_raises(BookMetadata::Unavailable) { @provider.search(query("The Hobbit")) }
  end
end
