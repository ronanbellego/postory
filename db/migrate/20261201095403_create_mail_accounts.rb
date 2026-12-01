class CreateMailAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :mail_accounts do |t|
      t.references :user, null: false, foreign_key: true, index: false
      t.string :provider, null: false
      t.string :address, null: false
      t.text :access_token
      t.text :refresh_token
      t.datetime :token_expires_at
      t.string :scopes
      t.string :sync_cursor
      t.datetime :last_synced_at
      t.string :status, null: false

      t.timestamps
    end

    add_index :mail_accounts, [:user_id, :provider, :address], unique: true
  end
end
