require "test_helper"
require "minitest/mock"

class FetchBookMetadataJobTest < ActiveJob::TestCase
  setup do
    @book = Book.create!(title: "The Hobbit",
                         authors: [Author.create!(first_name: "J.R.R.", last_name: "Tolkien")])
  end

  test "enriches the book" do
    result = BookMetadata::Result.new(source: "fake", title: "The Hobbit",
                                      description: "A hobbit's tale.")

    BookMetadata::Lookup.stub(:default_providers, [stub_provider(result)]) do
      FetchBookMetadataJob.perform_now(@book)
    end

    assert_equal "A hobbit's tale.", @book.reload.description
  end

  test "retries later when the providers are unavailable" do
    down = Object.new
    def down.search(_query) = raise(BookMetadata::Unavailable, "down")

    BookMetadata::Lookup.stub(:default_providers, [down]) do
      assert_enqueued_with(job: FetchBookMetadataJob) do
        FetchBookMetadataJob.perform_now(@book)
      end
    end
  end

  private

  def stub_provider(result)
    provider = Object.new
    provider.define_singleton_method(:search) { |_query| result }
    provider
  end
end
