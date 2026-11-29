require "test_helper"

class BookSeriesPositionTest < ActiveSupport::TestCase
  test "links books to a series with their reading position" do
    assert_equal [1.0, 1.5], series(:one).book_series_positions.order(:position).pluck(:position)
    assert_equal [series(:one)], books(:one).series.to_a
  end

  test "a book appears in a series only once" do
    assert_raises(ActiveRecord::RecordNotUnique) do
      BookSeriesPosition.create!(book: books(:one), series: series(:one), position: 3)
    end
  end
end
