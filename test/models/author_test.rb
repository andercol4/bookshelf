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
require "test_helper"

class AuthorTest < ActiveSupport::TestCase
  test "find_or_create_by_name keeps every word after the first as the last name" do
    author = Author.find_or_create_by_name("Ursula K. Le Guin")

    assert_equal ["Ursula", "K. Le Guin"], [author.first_name, author.last_name]
    assert_equal author, Author.find_or_create_by_name("  Ursula  K. Le   Guin ")
  end
end
