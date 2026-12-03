class CreateSuggestions < ActiveRecord::Migration[8.1]
  def change
    create_table :suggestions do |t|
      # Sources
      t.references :email, null: false, foreign_key: true
      t.references :project, null: true, foreign_key: true
      t.references :document, null: true, foreign_key: true

      # Nature et statut de la suggestion
      t.string :kind, null: false
      t.string :status, null: false, default: "pending"

      # Données extraites par l'IA
      t.jsonb :payload, null: false, default: {}
      t.jsonb :evidence, null: false, default: {}
      t.decimal :confidence, precision: 5, scale: 4

      # Provenance de l'information
      t.string :source_type, null: false
      t.jsonb :source_reference, null: false, default: {}

      # Traçabilité et prévention des doublons
      t.string :fingerprint, null: false

      # Traçabilité du traitement IA
      t.string :provider
      t.string :model
      t.string :prompt_version

      t.timestamps
    end

    add_index :suggestions, [:email_id, :fingerprint],
              unique: true,
              name: "index_suggestions_on_email_and_fingerprint"

    add_index :suggestions, [:project_id, :status]
  end
end
