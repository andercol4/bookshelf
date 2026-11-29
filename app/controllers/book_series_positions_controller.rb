class BookSeriesPositionsController < ApplicationController
  before_action :find_book
  before_action :find_book_series_position, only: [:edit, :update, :destroy]

  def new
    @book_series_position = @book.book_series_positions.build
  end

  def create
    @book_series_position = @book.book_series_positions.build(
      params.require(:book_series_position).permit(:series_name, :position)
    )
    save_or_render :new
  end

  def edit
  end

  def update
    @book_series_position.assign_attributes(params.require(:book_series_position).permit(:position))
    save_or_render :edit
  end

  def destroy
    @book_series_position.destroy!
    render_series_list
  end

  private

  def save_or_render(form_action)
    if @book_series_position.save
      render_series_list
    else
      render form_action, status: :unprocessable_content
    end
  end

  def render_series_list
    respond_to do |format|
      format.turbo_stream { render :create }
      format.html { redirect_to book_path(@book) }
    end
  end

  def find_book
    @book = Book.find(params[:book_id])
  end

  def find_book_series_position
    @book_series_position = @book.book_series_positions.find(params[:id])
  end
end
