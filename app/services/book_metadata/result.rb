module BookMetadata
  # Provider-agnostic book metadata. Every provider maps its API's response
  # into one of these, so callers never see API-specific shapes.
  #
  # source     - provider identifier, e.g. "open_library"
  # source_id  - the provider's own id for the record (e.g. "/works/OL27448W")
  # source_url - human-facing page for the record on the provider's site
  # isbns      - ISBNs for the specific edition matched (may be empty)
  Result = Data.define(
    :source, :source_id, :source_url,
    :title, :subtitle, :authors, :description,
    :publisher, :published_date, :page_count,
    :isbns, :subjects, :series, :cover_url
  ) do
    def initialize(
      source:, title:, source_id: nil, source_url: nil, subtitle: nil, authors: [],
      description: nil, publisher: nil, published_date: nil, page_count: nil,
      isbns: [], subjects: [], series: nil, cover_url: nil
    )
      super(
        source:, source_id:, source_url:, title:, subtitle:, authors:, description:,
        publisher:, published_date:, page_count:, isbns:, subjects:, series:, cover_url:
      )
    end
  end
end
