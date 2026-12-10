# Suivi d'un événement ou d'une tâche (#230) : sa création, puis chaque modification, avec son auteur (un
# utilisateur, ou l'agent par une suggestion acceptée) et le mail d'où elle vient
class CreateEventChanges < ActiveRecord::Migration[8.1]
  def change
    create_table :event_changes do |t|
      t.references :event, null: false, foreign_key: { on_delete: :cascade }
      t.references :user, foreign_key: { on_delete: :nullify }
      t.references :suggestion, foreign_key: { on_delete: :nullify }
      t.references :email, foreign_key: { on_delete: :nullify }
      t.string :action, null: false
      t.jsonb :field_changes, null: false, default: {}
      t.timestamps
    end
  end
end
