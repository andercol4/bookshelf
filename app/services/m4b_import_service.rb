class M4bImportService
  COVER_ART_FORMATS = {
    TagLib::MP4::CoverArt::JPEG => ["jpg", "image/jpeg"],
    TagLib::MP4::CoverArt::PNG => ["png", "image/png"],
    TagLib::MP4::CoverArt::BMP => ["bmp", "image/bmp"],
    TagLib::MP4::CoverArt::GIF => ["gif", "image/gif"],
  }.freeze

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
    book = nil

    # m4b is an MP4 audio container, so read its metadata with TagLib's MP4 reader.
    TagLib::MP4::File.open(file.path) do |m4b|
      tag = m4b.tag
      book = @book || Book.find_or_initialize_by(title: tag.title)

      # Prefer the artist tag for the author, falling back to the album artist
      # (aART) tag when artist is blank.
      author_name = tag.artist.presence || tag.item_map["aART"]&.to_string_list&.first
      if author_name.present?
        first_name, last_name = author_name.split(' ', 2)
        author = Author.find_or_create_by(first_name:, last_name:)
        book.authors << author unless book.authors.include?(author)
      end

      # Never replace a cover the book already has.
      cover = tag.item_map["covr"]&.to_cover_art_list&.first
      if cover && !book.cover_image.attached?
        extension, content_type = COVER_ART_FORMATS.fetch(cover.format, ["jpg", "image/jpeg"])
        book.cover_image.attach(
          io: StringIO.new(cover.data),
          filename: "cover.#{extension}",
          content_type:
        )
      end
    end

    @book_copy = book.book_copies.build(book_format: :audiobook)
    book_copy.file.attach(file)
    book.save
    book_copy.save
    FetchBookMetadataJob.perform_later(book) if book.persisted?

    book
  end

  private

  attr_reader :file
end
