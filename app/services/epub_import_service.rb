class EpubImportService
  def self.call(file)
    new(file).call
  end

  def initialize(file)
    @file = file
  end

  def call
    epub = EPUB::Parser.parse(file.path)
    book = Book.find_or_initialize_by(title: epub.metadata.title)

    authors = epub.metadata.creators.map(&:content)
    authors.each do |author|
      first_name, last_name = author.split(' ')
      author = Author.find_or_create_by(first_name:, last_name:)
      book.authors << author unless book.authors.include?(author)
    end

    cover_image = epub.cover_image
    basename = File.basename(cover_image.href.to_s)
    path = "tmp/#{basename}"
    cover_file = File.open path, 'wb'
    cover_file.write cover_image.read
    book.cover_image.attach(io: File.open(path), filename: basename)

    book_copy = book.book_copies.build
    book_copy.file.attach(io: File.open(file.path), filename: file.original_filename)
    book.save
    book_copy.save
    File.delete(path) if File.exist?(path)

    book
  end

  private

  attr_reader :file
end
