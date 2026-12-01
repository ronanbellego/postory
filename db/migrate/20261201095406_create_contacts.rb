class CreateContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.string :address
      t.string :name
      t.string :organization
      t.string :phone
      t.string :role
      t.string :tag
      t.datetime :reviewed_at

      t.timestamps
    end

    add_index :contacts, [:project_id, :address], unique: true
    add_index :contacts, [:project_id, :organization]
  end
end
