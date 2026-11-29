require "test_helper"

class BookMetadata::TitleTest < ActiveSupport::TestCase
  def clean(title)
    BookMetadata::Title.clean(title)
  end

  test "drops bracketed notes about the file" do
    assert_equal "The Hobbit", clean("The Hobbit (Unabridged)")
    assert_equal "The Way of Kings", clean("The Way of Kings (The Stormlight Archive, Book 1)")
    frugal = "The Frugal Wizard's Handbook for Surviving Medieval England"
    assert_equal frugal, clean("#{frugal} [Dramatized Adaptation]")
  end

  test "drops trailing edition and 'A Novel' notes" do
    assert_equal "The Hobbit", clean("The Hobbit Unabridged")
    assert_equal "Dune", clean("Dune - Unabridged Audiobook")
    assert_equal "Project Hail Mary", clean("Project Hail Mary: A Novel")
  end

  test "leaves titles that merely contain those words alone" do
    assert_equal "Writing a Novel", clean("Writing a Novel")
    lion = "The Lion, the Witch and the Wardrobe"
    assert_equal lion, clean(lion)
  end

  def split(title)
    BookMetadata::Title.split(title)
  end

  test "splits main title from subtitle" do
    assert_equal ["Mistborn", "The Final Empire"], split("Mistborn: The Final Empire")
    assert_equal ["Dune", "Deluxe Edition"], split("Dune - Deluxe Edition")
    assert_equal ["The Hobbit", "There and Back Again"],
                 split("The Hobbit, or There and Back Again")
    lion = "The Lion, the Witch and the Wardrobe"
    assert_equal [lion, nil], split(lion)
  end
end
