module OpenLibrary
  # Adapts Open Library to the BookMetadata provider interface: makes the API
  # calls through OpenLibrary::Client and maps the responses into
  # BookMetadata::Result. Everything Open Library-specific about the response
  # shapes lives here.
  class MetadataProvider
    SOURCE = "open_library".freeze
    MAX_AUTHORS = 3

    def initialize(client: Client.new)
      @client = client
    end

    def find_by_isbn(isbn)
      edition = client.edition_by_isbn(isbn)
      return nil unless edition

      work_key = edition.dig("works", 0, "key")
      work = (work_key && client.work(work_key)) || {}
      from_edition(edition, work)
    rescue Client::Error => e
      raise BookMetadata::Unavailable, "Open Library: #{e.message}"
    end

    # Tries each of the query's title variants until one turns up a match.
    def search(query)
      query.search_titles.each do |title|
        docs = client.search(title:, author: query.author).fetch("docs", [])
        doc = query.best_match(docs) { |d| candidate(d) }
        next unless doc

        work = client.work(doc["key"]) || {}
        return from_search_doc(doc, work)
      end
      nil
    rescue Client::Error => e
      raise BookMetadata::Unavailable, "Open Library: #{e.message}"
    end

    private

    attr_reader :client

    def candidate(doc)
      BookMetadata::TitleQuery::Candidate.new(
        title: doc["title"], subtitle: doc["subtitle"], authors: Array(doc["author_name"]),
        popularity: doc["edition_count"]
      )
    end

    def from_edition(edition, work)
      BookMetadata::Result.new(
        source: SOURCE,
        source_id: work["key"] || edition["key"],
        source_url: page_url(work["key"] || edition["key"]),
        title: edition["title"] || work["title"],
        subtitle: edition["subtitle"] || work["subtitle"],
        authors: author_names(edition["authors"] || work_author_refs(work)),
        description: text(work["description"]) || text(edition["description"]),
        publisher: Array(edition["publishers"]).first,
        published_date: edition["publish_date"],
        page_count: edition["number_of_pages"],
        isbns: Array(edition["isbn_13"]) + Array(edition["isbn_10"]),
        subjects: Array(work["subjects"]),
        series: Array(edition["series"]).first,
        cover_url: cover_url(Array(edition["covers"]) + Array(work["covers"]))
      )
    end

    # Search results describe a work, not a specific edition, so there are no
    # edition ISBNs or publisher to report (the doc's publisher list spans
    # every edition, so picking one would be arbitrary).
    def from_search_doc(doc, work)
      BookMetadata::Result.new(
        source: SOURCE,
        source_id: doc["key"],
        source_url: page_url(doc["key"]),
        title: doc["title"],
        subtitle: doc["subtitle"],
        authors: Array(doc["author_name"]),
        description: text(work["description"]),
        published_date: doc["first_publish_year"]&.to_s,
        page_count: doc["number_of_pages_median"],
        subjects: Array(work["subjects"]).presence || Array(doc["subject"]),
        cover_url: cover_url([doc["cover_i"]] + Array(work["covers"]))
      )
    end

    # Edition records only reference authors by key, so their names need a
    # lookup each.
    def author_names(refs)
      Array(refs).first(MAX_AUTHORS).filter_map do |ref|
        key = ref["key"]
        key && client.author(key)&.dig("name")
      end
    end

    def work_author_refs(work)
      Array(work["authors"]).filter_map { |entry| entry["author"] }
    end

    # Descriptions come back either as a plain string or as
    # {"type" => "/type/text", "value" => "..."}.
    def text(value)
      (value.is_a?(Hash) ? value["value"] : value).presence
    end

    # Open Library uses -1 as a placeholder for "no cover".
    def cover_url(ids)
      id = ids.compact.find(&:positive?)
      id && Client.cover_url(id)
    end

    def page_url(key)
      key && "#{Client::BASE_URL}#{key}"
    end
  end
end
