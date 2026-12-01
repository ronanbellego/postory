class CreateEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :events do |t|
      t.references :project, null: false, foreign_key: true, index: false
      t.references :contact, foreign_key: true
      t.references :email, foreign_key: true
      t.string :kind, null: false
      t.string :phase
      t.string :title
      t.date :starts_on
      t.date :ends_on
      t.string :status

      t.timestamps
    end

    add_index :events, [:project_id, :kind, :starts_on]
    add_index :events, [:project_id, :phase]
  end
end
