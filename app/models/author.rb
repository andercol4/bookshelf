# == Schema Information
#
# Table name: authors
#
#  id         :bigint           not null, primary key
#  first_name :string
#  last_name  :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Author < ApplicationRecord
  has_many :book_authors
  has_many :books, through: :book_authors
  def name
    "#{first_name} #{last_name}"
  end
end
