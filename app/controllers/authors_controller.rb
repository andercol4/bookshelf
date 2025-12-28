class AuthorsController < ApplicationController
  before_action :find_author, except: [:index, :new, :create]

  def index
    @authors = Author.all
    # For the NewAuthor turbo frame form on index
    @author = Author.new
  end

  def show
  end

  def new
    @author = Author.new
  end

  def create
    author_params_permitted = author_params
    @author = Author.new(author_params_permitted)
    respond_to do |format|
      if @author.save
        format.turbo_stream
        format.html { redirect_to authors_path, notice: "Author created" }
      else
        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "NewAuthor",
            partial: "authors/form",
            locals: { author: @author }
          ), status: :unprocessable_entity
        end
        format.html { render :new, status: :unprocessable_entity }
      end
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
