class BooksController < ApplicationController
  before_action :find_book, except: [:index, :new, :create, :import, :new_import]

  IMPORT_SERVICES_BY_EXTENSION = {
    "epub" => EpubImportService,
    "m4a" => M4bImportService,
    "mp4" => M4bImportService,
    "m4b" => M4bImportService,
  }.freeze

  def index
    @books = Book.includes(
      :authors, :cover_image_attachment, book_copies: { file_attachment: :blob }
    )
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

  def import
    file = params[:file]
    return unless file

    extension = File.extname(file.original_filename).delete_prefix(".").downcase
    service = IMPORT_SERVICES_BY_EXTENSION[extension]

    respond_to do |format|
      if service
        @book = service.call(file)
        format.turbo_stream { render :create }
      else
        flash.alert = "Unsupported file type: #{extension}"
        format.turbo_stream { render "show_errors" }
      end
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
