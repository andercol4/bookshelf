module BookMetadata
  # The entry point for finding metadata about a book. Knows nothing about any
  # particular API: it asks each provider in turn and returns the first
  # BookMetadata::Result it gets, or nil if nobody found a match.
  #
  #   BookMetadata::Lookup.call(isbn: "9780261102354")
  #   BookMetadata::Lookup.call(title: "The Hobbit", author: "J.R.R. Tolkien")
  #
  # An exact ISBN lookup is tried against every provider before falling back
  # to the fuzzier title/author search.
  #
  # A provider is any object responding to:
  #   find_by_isbn(isbn)            -> Result or nil
  #   search(title:, author: nil)   -> Result or nil
  # and raising BookMetadata::Unavailable when it can't answer right now.
  #
  # Raises BookMetadata::Unavailable when no result was found and at least one
  # provider was unavailable, because "no match" can't be trusted in that case.
  class Lookup
    def self.call(**query)
      new.call(**query)
    end

    def self.default_providers
      [OpenLibrary::MetadataProvider.new]
    end

    def initialize(providers: self.class.default_providers)
      @providers = providers
    end

    def call(isbn: nil, title: nil, author: nil)
      @failures = []
      isbn = Isbn.normalize(isbn)

      result = (isbn && first_result { |provider| provider.find_by_isbn(isbn) }) ||
               (title.present? && first_result do |provider|
                  provider.search(title:, author: author.presence)
                end)
      return result if result

      raise failures.last if failures.any?

      nil
    end

    private

    attr_reader :providers, :failures

    def first_result
      providers.each do |provider|
        result = yield provider
        return result if result
      rescue Unavailable => e
        failures << e
      end
      nil
    end
  end
end
