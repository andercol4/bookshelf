require "test_helper"

class BookMetadata::IsbnTest < ActiveSupport::TestCase
  test "normalizes hyphenated and urn-prefixed ISBN-13s" do
    assert_equal "9780261102354", BookMetadata::Isbn.normalize("978-0-261-10235-4")
    assert_equal "9780261102354", BookMetadata::Isbn.normalize("urn:isbn:9780261102354")
  end

  test "normalizes ISBN-10s including a trailing X" do
    assert_equal "0261102354", BookMetadata::Isbn.normalize("0 261 10235 4")
    assert_equal "080442957X", BookMetadata::Isbn.normalize("0-8044-2957-x")
  end

  test "rejects values with a bad checksum or wrong shape" do
    assert_nil BookMetadata::Isbn.normalize("9780261102355")
    assert_nil BookMetadata::Isbn.normalize("urn:uuid:00000000-0000-0000-0000-000000000001")
    assert_nil BookMetadata::Isbn.normalize(nil)
    assert_nil BookMetadata::Isbn.normalize("")
  end
end
