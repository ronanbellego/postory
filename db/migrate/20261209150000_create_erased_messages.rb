# Mails effacés (#165) : l'empreinte SHA-256 de leur Message-ID, pour que l'import Gmail ne les ramène pas.
# Ni le Message-ID ni le contenu du mail ne sont gardés.
class CreateErasedMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :erased_messages do |t|
      t.string :message_id_digest, null: false
      t.timestamps
    end
    add_index :erased_messages, :message_id_digest, unique: true
  end
end
