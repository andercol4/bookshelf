require "net/http"

module OpenLibrary
  # Thin HTTP wrapper around the Open Library API
  # (https://openlibrary.org/developers/api). Returns parsed JSON hashes
  # exactly as Open Library sends them; mapping into app-level objects happens
  # in OpenLibrary::MetadataProvider.
  #
  # Returns nil for 404s. Raises OpenLibrary::Client::Error for anything else
  # that isn't a successful response (RateLimited for 429s).
  #
  # Open Library allows 1 request/second for anonymous clients and 3/second
  # for clients that identify themselves, so set OPEN_LIBRARY_CONTACT (an
  # email or URL) to be sent in the User-Agent.
  class Client
    BASE_URL = "https://openlibrary.org".freeze
    COVERS_URL = "https://covers.openlibrary.org".freeze
    MAX_REDIRECTS = 3
    SEARCH_FIELDS = %w(
      key title subtitle author_name first_publish_year
      number_of_pages_median subject cover_i edition_count
    ).join(",").freeze
    NETWORK_ERRORS = [
      Timeout::Error, SocketError, SystemCallError, EOFError, IOError,
      OpenSSL::SSL::SSLError, Net::HTTPBadResponse, Net::ProtocolError,
    ].freeze

    class Error < StandardError; end

    class RateLimited < Error; end

    def self.cover_url(cover_id, size: "L")
      "#{COVERS_URL}/b/id/#{cover_id}-#{size}.jpg"
    end

    def initialize(contact: ENV.fetch("OPEN_LIBRARY_CONTACT", nil), open_timeout: 5,
                   read_timeout: 10)
      @user_agent = ["Bookshelf/1.0", ("(#{contact})" if contact.present?)].compact.join(" ")
      @open_timeout = open_timeout
      @read_timeout = read_timeout
    end

    # GET /isbn/:isbn.json -- the edition record for an ISBN.
    def edition_by_isbn(isbn)
      get("/isbn/#{URI.encode_uri_component(isbn)}.json")
    end

    # GET /works/:id.json -- key is the "/works/OL...W" value from other responses.
    def work(key)
      get("#{checked_key(key, "works")}.json")
    end

    # GET /authors/:id.json -- key is the "/authors/OL...A" value from other responses.
    def author(key)
      get("#{checked_key(key, "authors")}.json")
    end

    # GET /search.json -- returns the raw response ({"numFound" =>, "docs" => [...]}).
    def search(title:, author: nil, limit: 10)
      get("/search.json", title:, author:, limit:, fields: SEARCH_FIELDS) || { "docs" => [] }
    end

    private

    attr_reader :user_agent, :open_timeout, :read_timeout

    def checked_key(key, kind)
      return key if key.to_s.match?(%r{\A/#{kind}/OL\d+[A-Z]\z})

      raise ArgumentError, "not an Open Library #{kind} key: #{key.inspect}"
    end

    def get(path, params = {})
      uri = URI.join(BASE_URL, path)
      query = params.compact
      uri.query = URI.encode_www_form(query) if query.any?
      fetch(uri, MAX_REDIRECTS)
    end

    def fetch(uri, redirects_left)
      response = request(uri)

      case response
      when Net::HTTPSuccess then parse(response)
      when Net::HTTPNotFound then nil
      when Net::HTTPRedirection then follow(uri, response, redirects_left)
      when Net::HTTPTooManyRequests then raise RateLimited,
"rate limited by Open Library (#{uri.path})"
      else raise Error, "Open Library returned #{response.code} for #{uri.path}"
      end
    end

    # /isbn/:isbn.json redirects to the edition's /books/ URL.
    def follow(uri, response, redirects_left)
      raise Error, "too many redirects from Open Library (#{uri.path})" if redirects_left.zero?

      target = URI.join(uri, response["location"].to_s)
      raise Error, "refusing redirect to #{target.host}" unless target.host == uri.host

      fetch(target, redirects_left - 1)
    end

    def request(uri)
      Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
                                          open_timeout:, read_timeout:) do |http|
        http.request(Net::HTTP::Get.new(uri, "User-Agent" => user_agent,
                                             "Accept" => "application/json"))
      end
    rescue *NETWORK_ERRORS => e
      raise Error, "could not reach Open Library: #{e.class}: #{e.message}"
    end

    def parse(response)
      JSON.parse(response.body)
    rescue JSON::ParserError => e
      raise Error, "unparseable response from Open Library: #{e.message}"
    end
  end
end
