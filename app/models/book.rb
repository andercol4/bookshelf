# == Schema Information
#
# Table name: books
#
#  id             :bigint           not null, primary key
#  title          :string
#  description    :text
#  link           :text
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#  publication_id :bigint
#  isbn           :string
#
class Book < ApplicationRecord
  has_many :book_authors, dependent: :destroy
  has_many :authors, through: :book_authors

  has_many :book_copies, dependent: :destroy

  has_many :book_series_positions, dependent: :destroy
  has_many :series, through: :book_series_positions

  belongs_to :publication, optional: true

  has_one_attached :cover_image do |attachable|
    attachable.variant(:thumb, resize_to_limit: [100, 100])
  end

  accepts_nested_attributes_for :book_copies, reject_if: :all_blank, allow_destroy: true
  validates :authors, :length => { :minimum => 1, message: "is too short (minimum is 1)" }
  # BookCopy's uniqueness check can't see unsaved siblings, e.g. two epubs from the nested form.
  validate :one_copy_per_digital_format

  # The book an imported file belongs to: same ISBN, else same title. A blank title matches nothing.
  def self.for_import(title:, isbn: nil)
    (isbn && find_by(isbn:)) || (title.present? && find_by(title:)) || new(title:)
  end

  def one_copy_per_digital_format
    formats = book_copies.reject(&:marked_for_destruction?).map(&:book_format)
    digital = formats.select { |f| f.in?(%w(ereader audiobook)) }
    return if digital.uniq.size == digital.size

    errors.add(:book_copies, "can only include one epub and one audiobook")
  end

  def epub_copy
    book_copies.find do |copy|
      copy.file.attached? && copy.file.filename.extension_without_delimiter.casecmp?("epub")
    end
  end
end
