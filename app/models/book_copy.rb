# == Schema Information
#
# Table name: book_copies
#
#  id          :bigint           not null, primary key
#  book_id     :bigint           not null
#  book_format :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class BookCopy < ApplicationRecord
  belongs_to :book

  enum :book_format, { :ereader => 0, :audiobook => 1, :physical => 2 }

  # What an uploaded file must end in, per format; the same types the import accepts.
  FILE_EXTENSIONS = { "ereader" => %w(epub), "audiobook" => %w(m4b m4a mp4) }.freeze

  has_one_attached :file

  validate :file_attached?, if: :digital_copy?
  # Only on a new upload, so an existing file never blocks an unrelated save.
  validate :file_type_matches_format,
           if: -> { attachment_changes["file"] && FILE_EXTENSIONS.key?(book_format) }

  def file_attached?
    errors.add(:file, 'needs to be attached') if !file.attached?
  end

  def file_type_matches_format
    allowed = FILE_EXTENSIONS[book_format]
    return if allowed.include?(file.filename.extension_without_delimiter.downcase)

    list = allowed.map { |ext| ".#{ext}" }
    or_list = list.to_sentence(two_words_connector: " or ", last_word_connector: " or ")
    errors.add(:file, "must be #{or_list}")
  end

  def digital_copy?
    [:ereader, :audiobook].include?(book_format)
  end
end
