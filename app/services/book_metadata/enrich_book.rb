module BookMetadata
  # Looks a Book up and fills in fields that are still blank. Never overwrites
  # something already set, so manual edits always win.
  #
  # Returns the BookMetadata::Result that was applied, or nil if nothing matched.
  class EnrichBook
    def self.call(book, lookup: Lookup.new)
      new(book, lookup:).call
    end

    def initialize(book, lookup:)
      @book = book
      @lookup = lookup
    end

    def call
      result = lookup.call(isbn: book.isbn, title: book.title, author: book.authors.first&.name)
      return nil unless result

      apply(result)
      book.save! if book.changed?
      result
    end

    private

    attr_reader :book, :lookup

    def apply(result)
      fill(:description, result.description)
      fill(:link, result.source_url)
      fill_publication(result.publisher)
    end

    def fill(attribute, value)
      return if value.blank?
      return if book[attribute].present?

      book[attribute] = value
    end

    def fill_publication(name)
      return if name.blank?
      return if book.publication

      book.publication = Publication.find_or_create_by!(name:)
    end
  end
end
