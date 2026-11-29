class CreateBookSeriesPositions < ActiveRecord::Migration[8.1]
  def up
    create_table :book_series_positions do |t|
      t.references :book, null: false, foreign_key: true, index: false # covered by the unique index below
      t.references :series, null: false, foreign_key: true
      t.string :position
      t.timestamps
    end
    add_index :book_series_positions, [:book_id, :series_id], unique: true

    execute <<~SQL
      INSERT INTO book_series_positions (book_id, series_id, created_at, updated_at)
      SELECT id, series_id, NOW(), NOW() FROM books WHERE series_id IS NOT NULL
    SQL

    remove_reference :books, :series, foreign_key: true, index: true
  end

  def down
    add_reference :books, :series, foreign_key: true, index: true

    # A book in several series keeps only its first one on the way back.
    execute <<~SQL
      UPDATE books SET series_id = p.series_id
      FROM (SELECT DISTINCT ON (book_id) book_id, series_id FROM book_series_positions ORDER BY book_id, id) p
      WHERE books.id = p.book_id
    SQL

    drop_table :book_series_positions
  end
end
