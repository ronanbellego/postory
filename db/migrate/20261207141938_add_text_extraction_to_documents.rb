class AddTextExtractionToDocuments < ActiveRecord::Migration[8.1]
  def change
    add_column :documents, :extracted_text, :text
    add_column :documents, :extraction_status, :string, default: "pending", null: false
    add_column :documents, :extraction_error, :text
    add_column :documents, :extracted_at, :datetime

    add_index :documents, :extraction_status
  end
end
