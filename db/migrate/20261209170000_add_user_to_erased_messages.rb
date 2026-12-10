# Un mail effacé ne revient que chez les utilisateurs qui l'avaient reçu (#165, revue de #208) : l'empreinte est
# notée pour chacun d'eux, et l'import ne vérifie que celle de l'utilisateur qui importe. Un autre compte qui
# reçoit le même mail peut toujours l'importer.
# Les empreintes notées sans utilisateur (branche #165 avant cette migration, jamais en production) n'ont plus de
# sens : elles sont retirées.
class AddUserToErasedMessages < ActiveRecord::Migration[8.1]
  def up
    execute "DELETE FROM erased_messages"
    remove_index :erased_messages, :message_id_digest
    add_reference :erased_messages, :user, null: false, foreign_key: { on_delete: :cascade }, index: false
    add_index :erased_messages, %i[user_id message_id_digest], unique: true
  end

  def down
    remove_index :erased_messages, %i[user_id message_id_digest]
    remove_reference :erased_messages, :user, foreign_key: true
    execute "DELETE FROM erased_messages"
    add_index :erased_messages, :message_id_digest, unique: true
  end
end
