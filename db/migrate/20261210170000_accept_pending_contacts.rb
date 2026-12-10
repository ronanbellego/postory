# Les contacts tirés des en-têtes entrent dans l'Annuaire sans validation (#253) : ceux qui attendaient encore une
# validation (#172) sont acceptés. Les contacts refusés restent hors de l'Annuaire.
class AcceptPendingContacts < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE contacts SET status = 'accepted' WHERE status = 'pending'"
  end

  def down
    # Rien à défaire : on ne sait plus quels contacts attendaient une validation
  end
end
