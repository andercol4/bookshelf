# == Schema Information
#
# Table name: book_series_positions
#
#  id         :bigint           not null, primary key
#  book_id    :bigint           not null
#  series_id  :bigint           not null
#  position   :float
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class BookSeriesPosition < ApplicationRecord
  belongs_to :book
  belongs_to :series

  # Series listings always read in reading order; every query here wants it.
  default_scope { order(:position) } # rubocop:disable Airbnb/DefaultScope

  validates :series_id, uniqueness: { scope: :book_id, message: "already includes this book" }
  validates :position, numericality: true, allow_nil: true

  def series_name
    series&.name
  end

  # A new series is saved along with this record by belongs_to autosave.
  def series_name=(name)
    self.series = name.present? ? Series.find_or_initialize_by(name: name.strip) : nil
  end
end
