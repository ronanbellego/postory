# Validation des pièces et des contacts avant leur entrée dans la Bibliothèque et l'Annuaire (#172).
# Les lignes existantes sont acceptées d'office, sauf une pièce dont la suggestion a été refusée sans qu'une autre
# suggestion de la même pièce ait été acceptée. L'import crée ensuite les pièces et les contacts en « pending ».
class AddStatusToDocumentsAndContacts < ActiveRecord::Migration[8.1]
  def up
    add_column :documents, :status, :string, null: false, default: "accepted"
    add_column :contacts, :status, :string, null: false, default: "accepted"
    add_index :documents, %i[project_id status]
    add_index :contacts, %i[project_id status]

    execute <<~SQL.squish
      UPDATE documents SET status = 'rejected'
      WHERE id IN (SELECT document_id FROM suggestions WHERE kind = 'document' AND status = 'rejected')
        AND id NOT IN (SELECT document_id FROM suggestions
                       WHERE kind = 'document' AND status = 'accepted' AND document_id IS NOT NULL)
    SQL
  end

  def down
    remove_index :contacts, %i[project_id status]
    remove_index :documents, %i[project_id status]
    remove_column :contacts, :status
    remove_column :documents, :status
  end
end
