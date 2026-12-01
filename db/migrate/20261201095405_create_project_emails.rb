class CreateProjectEmails < ActiveRecord::Migration[8.1]
  def change
    create_table :project_emails do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.references :email, null: false, foreign_key: true
      t.references :added_by, foreign_key: { to_table: :users }

      t.timestamps
    end

    add_index :project_emails, [:project_id, :email_id], unique: true
  end
end
