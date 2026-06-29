class AdaptUsersForRailsAuth < ActiveRecord::Migration[8.1]
  def change
    remove_index :users, column: :reset_password_token, if_exists: true
    rename_column :users, :encrypted_password, :password_digest
    rename_column :users, :email, :email_address
    remove_column :users, :reset_password_token, :string
    remove_column :users, :reset_password_sent_at, :datetime
    remove_column :users, :remember_created_at, :datetime
    add_column :users, :admin, :boolean, default: false, null: false
  end
end
