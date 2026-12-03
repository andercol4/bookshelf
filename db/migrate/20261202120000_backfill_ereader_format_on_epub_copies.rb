# Epub imports used to save copies without a format; mark those as ereader.
class BackfillEreaderFormatOnEpubCopies < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL
      UPDATE book_copies SET book_format = 0
      WHERE book_format IS NULL AND id IN (
        SELECT a.record_id FROM active_storage_attachments a
        JOIN active_storage_blobs b ON b.id = a.blob_id
        WHERE a.record_type = 'BookCopy' AND a.name = 'file' AND b.filename ILIKE '%.epub'
      )
    SQL
  end

  def down
    # Irreversible in practice: can't tell backfilled rows from real ereader copies, and leaving them set is harmless.
  end
end
