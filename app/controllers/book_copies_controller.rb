# Adds, replaces and deletes a book's epub or audiobook file from its show page.
class BookCopiesController < ApplicationController
  before_action :find_book
  # Anyone signed in can add a missing format, as with import; changing a file is admin-only.
  before_action -> { authorize :admin, :access? }, only: [:update, :destroy]

  def create
    attrs = params.require(:book_copy)
    copy = @book.book_copies.build(book_format: attrs.require(:book_format))
    copy.file = attrs.require(:file)
    save_copy copy, "added"
  end

  def update
    copy = @book.book_copies.find(params[:id])
    copy.file = params.require(:book_copy).require(:file)
    save_copy copy, "replaced"
  end

  def destroy
    @book.book_copies.find(params[:id]).destroy!
    redirect_to @book, status: :see_other, notice: "File deleted."
  end

  private

  def save_copy(copy, done)
    if copy.save
      redirect_to @book, status: :see_other, notice: "File #{done}."
    else
      redirect_to @book, status: :see_other, alert: copy.errors.full_messages.to_sentence
    end
  end

  def find_book
    @book = Book.find(params[:book_id])
  end
end
