# Adds, replaces and deletes a book's epub or audiobook file from its show page.
# Add and Replace open a modal with the import form; the file's metadata is read into this book.
class BookCopiesController < ApplicationController
  before_action :find_book
  # Anyone signed in can add a missing format, as with import; changing a file is admin-only.
  before_action -> { authorize :admin, :access? }, only: [:edit, :update, :destroy]
  before_action :find_copy, only: [:edit, :update, :destroy]
  before_action :find_format, only: [:new, :create]

  def new
  end

  def create
    import "added"
  end

  def edit
  end

  # The old copy goes first so the new one passes the one-per-format check;
  # import rolls that back if the new file doesn't save.
  def update
    import("replaced") { @copy.destroy! }
  end

  def destroy
    @copy.destroy!
    redirect_to @book, status: :see_other, notice: "File deleted."
  end

  private

  def import(done)
    file = params.require(:file)
    extension = File.extname(file.original_filename).delete_prefix(".").downcase
    allowed = BookCopy::FILE_EXTENSIONS.fetch(@format)
    unless allowed.include?(extension)
      list = allowed.map { |ext| ".#{ext}" }
      or_list = list.to_sentence(two_words_connector: " or ", last_word_connector: " or ")
      return redirect_to @book, status: :see_other, alert: "File must be #{or_list}"
    end

    service_class = BooksController::IMPORT_SERVICES_BY_EXTENSION.fetch(extension)
    service = service_class.new(file, book: @book)
    copy = nil
    BookCopy.transaction do
      yield if block_given?
      service.call
      copy = service.book_copy
      raise ActiveRecord::Rollback unless copy.persisted?
    end
    if copy.persisted?
      redirect_to @book, status: :see_other, notice: "File #{done}."
    else
      redirect_to @book, status: :see_other, alert: copy.errors.full_messages.to_sentence
    end
  end

  def find_book
    @book = Book.find(params[:book_id])
  end

  def find_copy
    @copy = @book.book_copies.find(params[:id])
    @format = @copy.book_format
  end

  def find_format
    @format = params.require(:book_format)
    head :not_found unless BookCopy::FILE_EXTENSIONS.key?(@format)
  end
end
