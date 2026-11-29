require "test_helper"

class OpenLibrary::ClientTest < ActiveSupport::TestCase
  JSON_HEADERS = { "Content-Type" => "application/json" }.freeze

  setup do
    @client = OpenLibrary::Client.new(contact: "ops@example.com")
  end

  test "follows the ISBN redirect to the edition record" do
    stub_request(:get, "https://openlibrary.org/isbn/9780261102354.json").
      to_return(status: 302, headers: { "Location" => "/books/OL7353617M.json" })
    stub_request(:get, "https://openlibrary.org/books/OL7353617M.json").
      to_return(body: {
        key: "/books/OL7353617M",
        title: "The Fellowship of the Ring",
      }.to_json, headers: JSON_HEADERS)

    assert_equal "The Fellowship of the Ring", @client.edition_by_isbn("9780261102354")["title"]
  end

  test "identifies itself with the configured contact" do
    stub = stub_request(:get, "https://openlibrary.org/works/OL27448W.json").
      with(headers: { "User-Agent" => "Bookshelf/1.0 (ops@example.com)" }).
      to_return(body: "{}", headers: JSON_HEADERS)

    @client.work("/works/OL27448W")

    assert_requested stub
  end

  test "sends title, author and the field list to search" do
    stub = stub_request(:get, "https://openlibrary.org/search.json").
      with(query: {
        title: "The Hobbit", author: "Tolkien", limit: "10",
        fields: OpenLibrary::Client::SEARCH_FIELDS,
      }).
      to_return(body: { numFound: 0, docs: [] }.to_json, headers: JSON_HEADERS)

    assert_equal [], @client.search(title: "The Hobbit", author: "Tolkien")["docs"]
    assert_requested stub
  end

  test "omits a blank author from the search" do
    stub = stub_request(:get, "https://openlibrary.org/search.json").
      with(query: {
        title: "The Hobbit", limit: "10",
        fields: OpenLibrary::Client::SEARCH_FIELDS,
      }).
      to_return(body: { docs: [] }.to_json, headers: JSON_HEADERS)

    @client.search(title: "The Hobbit")

    assert_requested stub
  end

  test "returns nil for a 404" do
    stub_request(:get, "https://openlibrary.org/isbn/9780000000002.json").to_return(status: 404)

    assert_nil @client.edition_by_isbn("9780000000002")
  end

  test "raises RateLimited for a 429" do
    stub_request(:get, "https://openlibrary.org/works/OL1W.json").to_return(status: 429)

    assert_raises(OpenLibrary::Client::RateLimited) { @client.work("/works/OL1W") }
  end

  test "raises Error for server errors, timeouts and bad JSON" do
    stub_request(:get, "https://openlibrary.org/works/OL1W.json").to_return(status: 503)
    assert_raises(OpenLibrary::Client::Error) { @client.work("/works/OL1W") }

    stub_request(:get, "https://openlibrary.org/works/OL2W.json").to_timeout
    assert_raises(OpenLibrary::Client::Error) { @client.work("/works/OL2W") }

    stub_request(:get, "https://openlibrary.org/works/OL3W.json").to_return(body: "<html>")
    assert_raises(OpenLibrary::Client::Error) { @client.work("/works/OL3W") }
  end

  test "refuses to follow redirects off openlibrary.org" do
    stub_request(:get, "https://openlibrary.org/isbn/9780261102354.json").
      to_return(status: 302, headers: { "Location" => "https://evil.example.com/x.json" })

    assert_raises(OpenLibrary::Client::Error) { @client.edition_by_isbn("9780261102354") }
  end

  test "rejects keys that are not Open Library work or author keys" do
    assert_raises(ArgumentError) { @client.work("/../admin") }
    assert_raises(ArgumentError) { @client.author("/works/OL1W") }
  end
end
