class EpubImportService
  # The copy this import built; check persisted? to see whether it saved.
  attr_reader :book_copy

  # book: the book to add the file to; otherwise the one with the file's title, or a new one.
  def self.call(file, book: nil)
    new(file, book:).call
  end

  def initialize(file, book: nil)
    @file = file
    @book = book
  end

  def call
    epub = EPUB::Parser.parse(file.path)
    book = @book || Book.find_or_initialize_by(title: epub.metadata.title)
    book.isbn ||= isbn_from(epub)

    authors = epub.metadata.creators.map(&:content)
    authors.each do |author|
      first_name, last_name = author.split(' ')
      author = Author.find_or_create_by(first_name:, last_name:)
      book.authors << author unless book.authors.include?(author)
    end

    # Never replace a cover the book already has.
    cover_image = epub.cover_image
    if cover_image && !book.cover_image.attached?
      book.cover_image.attach(
        io: StringIO.new(cover_image.read),
        filename: File.basename(cover_image.href.to_s),
        content_type: cover_image.media_type
      )
    end

    @book_copy = book.book_copies.build(book_format: :ereader)
    book_copy.file.attach(io: File.open(file.path), filename: file.original_filename)
    book.save
    book_copy.save
    FetchBookMetadataJob.perform_later(book) if book.persisted?

    book
  end

  private

  attr_reader :file

  # Prefer identifiers the EPUB marks as ISBNs; otherwise accept any
  # identifier that is a checksum-valid ISBN.
  def isbn_from(epub)
    flagged, others = epub.metadata.identifiers.partition(&:isbn?)
    (flagged + others).lazy.filter_map { |id| BookMetadata::Isbn.normalize(id.content) }.first
  end
end
