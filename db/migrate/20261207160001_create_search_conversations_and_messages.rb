class CreateSearchConversationsAndMessages < ActiveRecord::Migration[8.0]
  def change
    create_table :search_conversations do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false, default: "Nouvelle conversation"
      t.timestamps
    end

    add_index :search_conversations, [:user_id, :updated_at]

    create_table :search_messages do |t|
      t.references :search_conversation, null: false, foreign_key: true
      t.string :role, null: false
      t.text :content, null: false
      t.jsonb :sources, null: false, default: []
      t.timestamps
    end

    add_index :search_messages, [:search_conversation_id, :created_at]
    add_check_constraint :search_messages,
                         "role IN ('user', 'assistant')",
                         name: "search_messages_valid_role"
  end
end
