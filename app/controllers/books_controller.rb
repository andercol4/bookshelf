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

    if (query = params[:q].to_s.strip).present?
      term = "%#{Book.sanitize_sql_like(query)}%"
      @books =
        if params[:by] == "author"
          # A subquery, so the preloaded authors list stays complete.
          by_author = Book.joins(:authors).
            where("CONCAT_WS(' ', authors.first_name, authors.last_name) ILIKE ?", term)
          @books.where(id: by_author.select(:id))
        else
          @books.where("books.title ILIKE ?", term)
        end
    end

    # Each checked format must have a file, matching what the card offers to download.
    (Array(params[:formats]) & BooksHelper::FORMAT_ICONS.keys).each do |format|
      with_file = BookCopy.where(book_format: format).joins(:file_attachment)
      @books = @books.where(id: with_file.select(:book_id))
    end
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
        importer = service.new(file)
        @book = importer.call
        # A format the book already has is rejected; say so instead of listing the book again.
        if importer.book_copy.persisted?
          format.turbo_stream { render :create }
        else
          flash.now.alert = importer.book_copy.errors.full_messages.to_sentence
          format.turbo_stream { render "show_errors" }
        end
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
