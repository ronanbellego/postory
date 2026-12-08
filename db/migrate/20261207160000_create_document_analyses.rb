class CreateDocumentAnalyses < ActiveRecord::Migration[8.1]
  def change
    create_table :document_analyses do |t|
      t.references :document, null: false, foreign_key: true
      t.references :requested_by, foreign_key: { to_table: :users }

      t.string :status, null: false, default: "queued"
      t.text :summary
      t.jsonb :result, null: false, default: {}
      t.jsonb :context_snapshot, null: false, default: {}

      t.string :provider
      t.string :model
      t.string :prompt_version
      t.datetime :started_at
      t.datetime :completed_at
      t.text :error_message

      t.timestamps
    end

    add_index :document_analyses, [:document_id, :created_at]
    add_index :document_analyses, :status

    add_check_constraint(
      :document_analyses,
      "status IN ('queued', 'running', 'completed', 'failed')",
      name: "document_analyses_valid_status"
    )
  end
end
