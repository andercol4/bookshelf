class AuthorsController < ApplicationController
  before_action :find_author, except: [:index, :new, :create]

  def index
    @authors = Author.all
  end

  def show
  end

  def new
    @author = Author.new
  end

  def create
    @author = Author.new(author_params)
    @author.save
    respond_to do |format|
      format.turbo_stream
    end
  end

  def edit
  end

  def update
    @author.assign_attributes(author_params)
    if @author.save
      redirect_to author_path(@author)
    else
      raise "TODO"
    end
  end

  def delete
    if @author.destroy
      redirect_to authors_path
    else
      raise "TODO"
    end
  end

  private

  def author_params
    params.require(:author).permit(
      :first_name, :last_name,
    )
  end

  def find_author
    @author = Author.find(params[:id])
  end
end
