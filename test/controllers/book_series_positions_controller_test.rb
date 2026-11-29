require "test_helper"

class BookSeriesPositionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @series = Series.create!(name: "Earthsea")
  end

  test "new renders the modal inside the modal frame" do
    get new_book_book_series_position_path(books(:one))

    assert_response :success
    assert_select "turbo-frame#modal dialog[data-controller=modal]"
    assert_select "datalist#series_names option[value=Earthsea]"
  end

  test "create adds the book to an existing series and closes the modal" do
    assert_difference -> { BookSeriesPosition.count } => 1, -> { Series.count } => 0 do
      post book_book_series_positions_path(books(:one)),
           as: :turbo_stream,
           params: { book_series_position: { series_name: " Earthsea ", position: "3" } }
    end

    assert_equal 3.0, books(:one).book_series_positions.find_by!(series: @series).position
    assert_select "turbo-stream[action=replace][target=book_series_positions]"
    assert_select "turbo-stream[action=update][target=modal]"
  end

  test "create makes a new series when the name is new" do
    assert_difference -> { Series.count } => 1 do
      post book_book_series_positions_path(books(:one)),
           as: :turbo_stream,
           params: { book_series_position: { series_name: "Discworld", position: "1" } }
    end

    assert_includes books(:one).series.pluck(:name), "Discworld"
  end

  test "create re-renders the modal with errors and saves nothing" do
    assert_no_difference -> { BookSeriesPosition.count } do
      post book_book_series_positions_path(books(:one)),
        params: { book_series_position: { series_name: series(:one).name, position: "4" } }
    end
    assert_response :unprocessable_content
    assert_select "dialog [role=alert]", /already includes this book/

    assert_no_difference -> { Series.count } do
      post book_book_series_positions_path(books(:one)),
        params: { book_series_position: { series_name: "Brand New", position: "abc" } }
    end
    assert_response :unprocessable_content
    assert_select "dialog [role=alert]", /not a number/
  end

  test "update changes only the position" do
    position = book_series_positions(:one)

    patch book_book_series_position_path(books(:one), position),
          as: :turbo_stream,
          params: { book_series_position: { position: "0.5", series_name: "Ignored" } }

    assert_response :success
    assert_equal 0.5, position.reload.position
    assert_equal series(:one), position.series
  end

  test "destroy removes the book from the series but keeps the series" do
    assert_difference -> { BookSeriesPosition.count } => -1, -> { Series.count } => 0 do
      delete book_book_series_position_path(books(:one), book_series_positions(:one)),
             as: :turbo_stream
    end

    assert_empty books(:one).series
    assert_select "turbo-stream[action=replace][target=book_series_positions]"
  end

  test "edit only finds positions belonging to the book" do
    get edit_book_book_series_position_path(books(:one), book_series_positions(:two))

    assert_response :not_found
  end
end
