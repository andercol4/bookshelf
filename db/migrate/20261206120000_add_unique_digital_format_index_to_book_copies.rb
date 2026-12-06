# One epub (ereader) and one audiobook copy per book; physical copies stay unlimited.
# Fails on existing duplicates rather than guessing which file to delete: remove the extras first.
class AddUniqueDigitalFormatIndexToBookCopies < ActiveRecord::Migration[8.1]
  def change
    add_index :book_copies, [:book_id, :book_format],
              unique: true, where: "book_format IN (0, 1)",
              name: "index_book_copies_one_digital_format_per_book"
  end
end
