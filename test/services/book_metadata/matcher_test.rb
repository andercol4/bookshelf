require "test_helper"

class BookMetadata::MatcherTest < ActiveSupport::TestCase
  def score(candidate_title, authors: [], subtitle: nil, **query)
    BookMetadata::Matcher.score(candidate_title, subtitle, authors, **query)
  end

  def primary_author(name)
    BookMetadata::Matcher.primary_author(name)
  end

  test "matches titles ignoring case, punctuation, accents and a leading article" do
    assert score("The Fellowship of the Ring", title: "fellowship of the ring")
    assert score("Les Misérables", title: "Les Miserables")
    assert score("The Frugal Wizard’s Handbook", title: "The Frugal Wizard's Handbook")
  end

  test "never matches a different book that starts with the same words" do
    assert_nil score("Dune Messiah", title: "Dune")
    assert_nil score("The Way of Kings, Part One", title: "The Way of Kings")
    assert_nil score("The Hobbit & The Lord of the Rings [collection/set]", title: "The Hobbit")
    assert_nil score("The Hobbit Companion", title: "The Hobbit")
    assert_nil score("Dune", title: "Dune Messiah")
  end

  test "ignores bracketed notes and edition suffixes on either side" do
    assert score("The Hobbit", title: "The Hobbit (Unabridged)")
    assert score("Project Hail Mary", title: "Project Hail Mary: A Novel")
  end

  test "an exact title, subtitle included, beats a main-title-only match" do
    exact = score("Mistborn", subtitle: "The Final Empire", title: "Mistborn: The Final Empire")
    main_only = score("Mistborn", title: "Mistborn: The Final Empire")

    assert_operator exact, :>, main_only
    assert_equal exact, score("Mistborn: The Final Empire", title: "Mistborn: The Final Empire")
  end

  test "tolerates a subtitle on one side but not two different subtitles" do
    assert score("The Hobbit, or There and Back Again", title: "The Hobbit")
    assert score("Mistborn", title: "Mistborn: The Final Empire")
    assert_nil score("Mistborn", subtitle: "Secret History", title: "Mistborn: The Final Empire")
  end

  test "requires the author's last name when an author is given" do
    wanted = { title: "The Hobbit", author: "J.R.R. Tolkien" }
    assert score("The Hobbit", authors: ["J. R. R. Tolkien"], **wanted)
    assert_nil score("The Hobbit", authors: ["Charles Dixon"], **wanted)
    assert_nil score("The Hobbit", authors: [], **wanted)
    assert score("The Hobbit", authors: ["Charles Dixon"], title: "The Hobbit", author: nil)
  end

  test "a full author name beats a last-name-only match" do
    full = score("Dune", authors: ["Frank Herbert"], title: "Dune", author: "Frank Herbert")
    last_only = score("Dune", authors: ["Brian Herbert"], title: "Dune", author: "Frank Herbert")

    assert_operator full, :>, last_only
  end

  test "reads 'Last, First' and multi-person author strings" do
    assert_equal "J.R.R. Tolkien", primary_author("Tolkien, J.R.R.")
    assert_equal "Brandon Sanderson", primary_author("Brandon Sanderson, Michael Kramer")
    assert_equal "Neil Gaiman", primary_author("Neil Gaiman & Terry Pratchett")
    assert_equal "Plato", primary_author("Plato")
    assert_nil primary_author(" ")
  end
end
