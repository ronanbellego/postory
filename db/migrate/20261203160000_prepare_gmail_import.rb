# Import Gmail par libellés (#7) : voir « Changements prévus pour l'import Gmail » dans
# docs/schema-base-de-donnees.md. L'adresse de réception par projet et les mails à trier sont abandonnés.
class PrepareGmailImport < ActiveRecord::Migration[8.1]
  def change
    # Libellés Gmail associés à un projet, chacun lié à la boîte reliée qui le porte
    create_table :project_labels do |t|
      t.references :project, null: false, foreign_key: true
      t.references :mail_account, null: false, foreign_key: true
      t.string :gmail_label_id, null: false
      t.string :name
      t.timestamps
    end
    add_index :project_labels, %i[project_id mail_account_id gmail_label_id], unique: true,
                                                                              name: "index_project_labels_uniqueness"

    # Identifiants Gmail du mail et de son fil, et libellés posés lors de la dernière synchronisation
    add_column :emails, :gmail_message_id, :string
    add_column :emails, :gmail_thread_id, :string
    add_column :emails, :label_ids, :string, array: true, default: [], null: false
    add_index :emails, %i[mail_account_id gmail_message_id], unique: true
    add_index :emails, :gmail_thread_id
    add_index :emails, :label_ids, using: :gin

    # Origine d'un rattachement (libellé ou fichier .eml) et retrait à la main. « file » par défaut : les
    # rattachements existants et ceux faits à la main n'ont pas de libellé, et la synchronisation ne les
    # retire jamais ; l'import Gmail écrit « label ».
    add_column :project_emails, :source, :string, null: false, default: "file"
    add_column :project_emails, :removed_at, :datetime

    # Abandonnés : l'adresse de réception par projet et les mails à trier
    remove_index :projects, :inbound_token, unique: true
    remove_column :projects, :inbound_token, :string
    remove_column :emails, :ignored_at, :datetime
  end
end
