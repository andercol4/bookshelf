require "test_helper"

class BookMetadata::MatcherTest < ActiveSupport::TestCase
  def match?(candidate_title, candidate_authors, **query)
    BookMetadata::Matcher.match?(candidate_title, candidate_authors, **query)
  end

  test "matches titles ignoring case, punctuation, accents and a leading article" do
    assert match?("The Fellowship of the Ring", [], title: "fellowship of the ring")
    assert match?("Les Misérables", [], title: "Les Miserables")
  end

  test "matches when one title extends the other" do
    assert match?("The Hobbit, or There and Back Again", [], title: "The Hobbit")
  end

  test "does not match a title that merely starts with the same letters" do
    refute match?("The Hobbitses", [], title: "The Hobbit")
    refute match?("The Two Towers", [], title: "The Hobbit")
  end

  test "requires a shared author last name when an author is given" do
    assert match?("The Hobbit", ["J. R. R. Tolkien"], title: "The Hobbit", author: "J.R.R. Tolkien")
    refute match?("The Hobbit", ["Someone Else"], title: "The Hobbit", author: "J.R.R. Tolkien")
    assert match?("The Hobbit", nil, title: "The Hobbit", author: nil)
  end
end
