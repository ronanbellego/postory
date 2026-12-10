# Suggestion de mise à jour (#230) : l'élément de la Timeline qu'elle modifie ; vide pour un nouvel élément
class AddEventToSuggestions < ActiveRecord::Migration[8.1]
  def change
    add_reference :suggestions, :event, foreign_key: { on_delete: :nullify }, null: true
  end
end
