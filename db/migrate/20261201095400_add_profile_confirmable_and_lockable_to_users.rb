class AddProfileConfirmableAndLockableToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.string :first_name

      ## Lockable
      t.integer :failed_attempts, default: 0
      t.datetime :locked_at

      ## Confirmable
      t.string :confirmation_token
      t.datetime :confirmed_at
      t.datetime :confirmation_sent_at
      t.string :unconfirmed_email
    end

    add_index :users, :confirmation_token, unique: true
  end
end
