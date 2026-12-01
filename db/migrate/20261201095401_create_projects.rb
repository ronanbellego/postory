class CreateProjects < ActiveRecord::Migration[8.1]
  def change
    create_table :projects do |t|
      t.string :title, null: false
      t.string :kind
      t.string :inbound_token, null: false
      t.string :status

      t.timestamps
    end

    add_index :projects, :inbound_token, unique: true
  end
end
