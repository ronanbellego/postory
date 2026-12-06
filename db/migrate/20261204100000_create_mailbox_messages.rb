# Identifiants et libellés Gmail par boîte, et non plus par mail (#139, option A). Un mail n'est stocké qu'une
# fois, mais chaque boîte qui le reçoit lui donne ses propres identifiants Gmail et pose ses propres libellés :
# une ligne par couple mail / boîte. Les colonnes posées sur emails par PrepareGmailImport, encore vides, partent.
class CreateMailboxMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :mailbox_messages do |t|
      t.references :email, null: false, foreign_key: true
      t.references :mail_account, null: false, foreign_key: true, index: false # couvert par les index composés
      t.string :gmail_message_id, null: false
      t.string :gmail_thread_id, null: false
      t.string :label_ids, array: true, default: [], null: false
      t.timestamps
    end
    add_index :mailbox_messages, %i[mail_account_id gmail_message_id], unique: true
    add_index :mailbox_messages, %i[mail_account_id gmail_thread_id]
    add_index :mailbox_messages, :label_ids, using: :gin

    remove_index :emails, %i[mail_account_id gmail_message_id], unique: true
    remove_index :emails, :gmail_thread_id
    remove_index :emails, :label_ids, using: :gin
    remove_column :emails, :gmail_message_id, :string
    remove_column :emails, :gmail_thread_id, :string
    remove_column :emails, :label_ids, :string, array: true, default: [], null: false
  end
end
