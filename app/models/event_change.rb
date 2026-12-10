# Une ligne du suivi d'un événement ou d'une tâche (#230) : sa création ou une modification, avec son auteur (un
# utilisateur ; l'agent quand la modification vient d'une suggestion acceptée) et le mail d'où elle vient.
# field_changes : { "ends_on" => ["2027-01-15", "2027-01-22"] }, vide pour une création.
class EventChange < ApplicationRecord
  ACTIONS = %w[created updated].freeze

  belongs_to :event, inverse_of: :event_changes
  belongs_to :user, optional: true
  belongs_to :suggestion, optional: true
  belongs_to :email, optional: true

  validates :action, inclusion: { in: ACTIONS }

  def created?
    action == "created"
  end
end
