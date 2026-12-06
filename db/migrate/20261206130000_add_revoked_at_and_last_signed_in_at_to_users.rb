class AddRevokedAtAndLastSignedInAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :revoked_at, :datetime
    add_column :users, :last_signed_in_at, :datetime

    # Best available history: sessions survive until sign-out, so older sign-ins show as "Never".
    reversible do |dir|
      dir.up do
        execute <<~SQL
          UPDATE users SET last_signed_in_at =
            (SELECT MAX(created_at) FROM sessions WHERE sessions.user_id = users.id)
        SQL
      end
    end
  end
end
