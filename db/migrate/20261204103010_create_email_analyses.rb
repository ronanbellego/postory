class CreateEmailAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :email_analyses do |t|
      # Email analysé
      t.references :email, null: false, foreign_key: true

      # Utilisateur à l'origine d'une relance manuelle
      t.references :requested_by, foreign_key: { to_table: :users }

      # Déclenchement et état du traitement
      t.string :trigger_source, null: false
      t.string :status, null: false, default: "queued"

      # Résultat global de l'analyse
      t.text :summary
      t.jsonb :result, null: false, default: {}
      t.jsonb :context_snapshot, null: false, default: {}

      # Traçabilité IA
      t.string :provider
      t.string :model
      t.string :prompt_version

      # Suivi de l'exécution
      t.datetime :started_at
      t.datetime :completed_at
      t.text :error_message

      t.timestamps
    end

    add_check_constraint :email_analyses,
                         "trigger_source IN ('automatic', 'manual')",
                         name: "email_analyses_valid_trigger_source"

    add_check_constraint :email_analyses,
                         "status IN ('queued', 'running', 'completed', 'failed')",
                         name: "email_analyses_valid_status"
  end
end
