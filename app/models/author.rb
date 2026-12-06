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
  # Every importer parses names this way, so one person from an epub and an m4b is one Author.
  def self.find_or_create_by_name(name)
    first_name, last_name = name.squish.split(" ", 2)
    find_or_create_by(first_name:, last_name:)
  end

  def name
    "#{first_name} #{last_name}"
  end
end
