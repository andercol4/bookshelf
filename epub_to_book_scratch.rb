book = Book.first
bc = book.book_copies.first
bcf = bc.file

bcf.open do |temp_file|
  temp_file = Tempfile.new
  temp_file.write(param)
  epub = EPUB::Parser.parse(temp_file)
  title = epub.metadata.title
  @book.title = title
  authors = epub.metadata.creators.map(&:content)
  authors.each do |author|
    first_name, last_name = author.split(' ')
    author = Author.find_or_create_by(first_name:, last_name:)
    @book.authors << author unless @book.authors.include?(author)
  end
  cover_image = epub.cover_image
  basename = File.basename(cover_image.href.to_s)
  path = "tmp/#{basename}"
  file = File.open path, 'wb'
  file.write cover_image.read
  file.rewind
  @book.cover_image.attach(io: File.open(path), filename: basename)
  @book.save
ensure
  File.delete(path) if File.exist?(path)
end
