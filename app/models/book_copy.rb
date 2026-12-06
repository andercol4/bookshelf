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

  # File types per format, matching the import services that read them
  # (BooksController::IMPORT_SERVICES_BY_EXTENSION).
  FILE_EXTENSIONS = { "ereader" => %w(epub), "audiobook" => %w(m4b m4a mp4) }.freeze

  has_one_attached :file

  validate :file_attached?, if: :digital_copy?
  # One epub and one audiobook per book; physical copies are unlimited (db index backs this).
  validates :book_format,
            if: -> { ereader? || audiobook? },
            uniqueness: { scope: :book_id, message: "already has a file for this book" }

  def file_attached?
    errors.add(:file, 'needs to be attached') if !file.attached?
  end

  def digital_copy?
    [:ereader, :audiobook].include?(book_format)
  end
end
