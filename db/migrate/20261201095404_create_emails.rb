class CreateEmails < ActiveRecord::Migration[8.1]
  def change
    create_table :emails do |t|
      t.references :user, null: false, foreign_key: true
      t.references :mail_account, foreign_key: true
      t.string :message_id, null: false
      t.string :from_address, null: false
      t.string :from_name
      t.string :to_addresses, array: true, default: []
      t.string :cc_addresses, array: true, default: []
      t.string :subject
      t.text :body_text
      t.datetime :sent_at
      t.string :in_reply_to
      t.datetime :ignored_at

      t.timestamps
    end

    add_index :emails, :message_id, unique: true
    add_index :emails, :from_address
    add_index :emails, :to_addresses, using: :gin
    add_index :emails, :cc_addresses, using: :gin
  end
end
