require "test_helper"

class BookSeriesPositionTest < ActiveSupport::TestCase
  test "links books to a series with their reading position" do
    assert_equal [series(:one)], books(:one).series.to_a
  end

  test "series lists its books in reading order" do
    assert_equal [1.5, 2.0], series(:one).book_series_positions.pluck(:position)
    assert_equal [books(:two), books(:one)], series(:one).books.to_a
  end

  test "series_name reuses an existing series by name" do
    position = BookSeriesPosition.new(book: books(:one), series_name: "  #{series(:two).name}  ")

    assert_equal series(:two), position.series
  end

  test "a book appears in a series only once" do
    duplicate = BookSeriesPosition.new(book: books(:one), series: series(:one), position: 3)

    assert_not duplicate.valid?
    assert_raises(ActiveRecord::RecordNotUnique) { duplicate.save!(validate: false) }
  end
end
