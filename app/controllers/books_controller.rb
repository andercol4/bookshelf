class BooksController < ApplicationController
  before_action :find_book, except: [:index, :new, :create, :import_from_epub, :new_import]

  def index
    @books = Book.all
  end

  def show
  end

  def new
    @book = Book.new(book_copies: [BookCopy.new])
  end

  def create
    @book = Book.new
    @book.assign_attributes(book_params)
    respond_to do |format|
      if @book.save
        format.turbo_stream
      else
        flash.alert = @book.errors.full_messages.join(", ")
        format.turbo_stream { render "show_errors" }
      end
    end
  end

  def import_from_epub
    @book = Book.new
    file = params[:file]
    return unless file
    epub = EPUB::Parser.parse(file.path)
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
    cover_file = File.open path, 'wb'
    cover_file.write cover_image.read
    @book.cover_image.attach(io: File.open(path), filename: basename)
    book_copy = @book.book_copies.build
    book_copy.file.attach(io: File.open(file.path), filename: file.original_filename)
    @book.save
    book_copy.save
    File.delete(path) if File.exist?(path)
    respond_to do |format|
      format.turbo_stream { render :create }
    end
  end

  def edit
  end

  def update
    @book.assign_attributes(book_params)
    if @book.save
      redirect_to book_path(@book)
    else
      raise "TODO"
    end
  end

  def delete
    if @book.destroy
      redirect_to books_path
    else
      raise "TODO"
    end
  end

  private

  def book_params
    params.require(:book).permit(
      :title, :description, :cover_image,
      author_ids: [],
      book_copies_attributes: [:id, :_destroy, :book_format, :file]
    )
  end

  def find_book
    @book = Book.find(params[:id])
  end
end
