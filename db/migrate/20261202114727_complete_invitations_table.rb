class CompleteInvitationsTable < ActiveRecord::Migration[8.1]
  def change
    add_reference :invitations, :project,
                  null: false, foreign_key: true

    add_reference :invitations, :invited_by,
                  null: false, foreign_key: { to_table: :users }

    add_reference :invitations, :accepted_by,
                  foreign_key: { to_table: :users }

    add_column :invitations, :email, :string, null: false
    add_column :invitations, :token_digest, :string, null: false
    add_column :invitations, :expires_at, :datetime, null: false
    add_column :invitations, :accepted_at, :datetime

    add_index :invitations, :token_digest, unique: true
    add_index :invitations, %i[project_id email]
  end
end
