class BooksController < ApplicationController
  before_action :find_book, except: [:index, :new, :create, :import_from_epub, :import_from_m4b, :new_import]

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
    file = params[:file]
    return unless file

    @book = EpubImportService.call(file)

    respond_to do |format|
      format.turbo_stream { render :create }
    end
  end

  def import_from_m4b
    file = params[:file]
    return unless file

    @book = M4bImportService.call(file)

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
