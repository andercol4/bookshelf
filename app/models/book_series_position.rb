# == Schema Information
#
# Table name: book_series_positions
#
#  id         :bigint           not null, primary key
#  book_id    :bigint           not null
#  series_id  :bigint           not null
#  position   :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class BookSeriesPosition < ApplicationRecord
  belongs_to :book
  belongs_to :series
end
