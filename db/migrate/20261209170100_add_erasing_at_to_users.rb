# Compte en cours de suppression (#165, revue de #208) : la date de la demande. Tant qu'elle est remplie, plus
# aucune connexion n'est acceptée (User#active_for_authentication?) et ses boîtes Gmail ne sont plus
# synchronisées ; le compte disparaît à la fin de l'effacement (AccountEraser).
class AddErasingAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :erasing_at, :datetime
  end
end
