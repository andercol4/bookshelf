require "test_helper"

class BookMetadata::TitleQueryTest < ActiveSupport::TestCase
  Candidate = BookMetadata::TitleQuery::Candidate

  def pick(query, records)
    query.best_match(records) do |r|
      Candidate.new(title: r[:title], subtitle: r[:subtitle], authors: r[:authors],
                    popularity: r[:popularity])
    end
  end

  test "cleans the title and author it searches with" do
    query = BookMetadata::TitleQuery.new(title: "The Hobbit (Unabridged)",
                                         author: "Tolkien, J.R.R.")

    assert_equal "The Hobbit", query.title
    assert_equal "J.R.R. Tolkien", query.author
  end

  test "searches the full title, then the main title when there is a subtitle" do
    assert_equal ["Mistborn: The Final Empire", "Mistborn"],
                 BookMetadata::TitleQuery.new(title: "Mistborn: The Final Empire").search_titles
    assert_equal ["Dune"], BookMetadata::TitleQuery.new(title: "Dune").search_titles
  end

  test "is not searchable when nothing is left after cleaning" do
    refute_predicate BookMetadata::TitleQuery.new(title: "(Unabridged)"), :searchable?
    refute_predicate BookMetadata::TitleQuery.new(title: nil), :searchable?
  end

  test "picks the best-scoring record rather than the first acceptable one" do
    query = BookMetadata::TitleQuery.new(title: "Dune", author: "Frank Herbert")
    records = [
      { title: "Dune Messiah", authors: ["Frank Herbert"] },
      { title: "Dune", authors: ["Brian Herbert", "Kevin J. Anderson"] },
      { title: "Dune", authors: ["Frank Herbert"] },
    ]

    assert_same records[2], pick(query, records)
  end

  test "breaks ties between equally good records by popularity" do
    query = BookMetadata::TitleQuery.new(title: "Dune", author: "Frank Herbert")
    records = [
      { title: "Dune", authors: ["Frank Herbert"], popularity: 1 },
      { title: "Dune", authors: ["Frank Herbert"], popularity: 240 },
    ]

    assert_same records[1], pick(query, records)
  end

  test "keeps the provider's order between equally good records" do
    query = BookMetadata::TitleQuery.new(title: "The Hobbit")
    records = [
      { title: "The Hobbit", authors: ["J.R.R. Tolkien"] },
      { title: "The Hobbit", authors: ["Charles Dixon"] },
    ]

    assert_same records[0], pick(query, records)
  end

  test "returns nil when nothing matches" do
    query = BookMetadata::TitleQuery.new(title: "The Hobbit")

    assert_nil pick(query, [{ title: "The Hobbit Companion", authors: ["David Day"] }])
  end
end
