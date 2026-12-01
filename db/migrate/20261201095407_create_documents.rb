class CreateDocuments < ActiveRecord::Migration[8.1]
  def change
    create_table :documents do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.references :email, foreign_key: true
      t.references :original, foreign_key: { to_table: :documents }
      t.string :name
      t.string :file_type
      t.string :tag
      t.string :checksum
      t.string :url
      t.datetime :received_at
      t.text :note

      t.timestamps
    end

    add_index :documents, [:project_id, :checksum], unique: true
  end
end
