# Fills in a book's blank details from outside metadata sources. Run after
# import so slow or failing API calls never hold up the upload.
class FetchBookMetadataJob < ApplicationJob
  queue_as :default

  retry_on BookMetadata::Unavailable, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  def perform(book)
    BookMetadata::EnrichBook.call(book)
  end
end
