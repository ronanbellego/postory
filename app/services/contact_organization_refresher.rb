# Recalcule l'organisation des contacts que l'ancienne règle avait nommés « Example », d'après le domaine réservé
# de leur adresse (#243) : « anne.legall@etude-legall.example.org » donne « Étude Legall ». Une organisation saisie
# par l'utilisateur n'est jamais touchée. Renvoie le nombre de contacts corrigés.
class ContactOrganizationRefresher
  STALE = "Example".freeze

  def call
    count = 0
    Contact.where(organization: STALE).find_each do |contact|
      contact.update!(organization: Contact.organization_for(contact.address))
      count += 1
    end
    count
  end
end
