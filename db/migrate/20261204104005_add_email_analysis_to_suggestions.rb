class AddEmailAnalysisToSuggestions < ActiveRecord::Migration[8.1]
  def change
    # Chaque suggestion appartient désormais à une analyse
    add_reference :suggestions, :email_analysis,
                  null: false,
                  foreign_key: true,
                  index: false

    # L'unicité ne dépend plus de l'email, mais de son analyse
    remove_index :suggestions,
                 name: "index_suggestions_on_email_and_fingerprint"

    add_index :suggestions,
              [:email_analysis_id, :fingerprint],
              unique: true,
              name: "index_suggestions_on_analysis_and_fingerprint"
  end
end
