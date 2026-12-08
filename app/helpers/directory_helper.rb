# Affichage de l'Annuaire
module DirectoryHelper
  # Libellé de l'étiquette des contacts sans organisation
  NO_ORGANIZATION = "Autres interlocuteurs".freeze
  VIEWS = { "contacts" => "Contacts", "web" => "Toile des échanges" }.freeze

  # Texte sur lequel porte la recherche de l'Annuaire : nom, adresse, rôle et organisation
  def directory_search_text(contact)
    [contact.name, contact.address, contact.role, contact.organization].compact_blank.join(" ")
  end

  def directory_count(count, singular, plural = "#{singular}s")
    "#{count} #{count > 1 ? plural : singular}"
  end

  # « 24 nov. », ou « 24 nov. 2025 » hors de l'année en cours ; un tiret sans échange
  def directory_date(time)
    return "—" unless time

    date = time.to_date
    l(date, format: date.year == Date.current.year ? :timeline : :timeline_with_year)
  end

  # Place du contact dans un mail : expéditeur, destinataire ou en copie
  CONTACT_MAIL_POSITIONS = { "from" => "Expéditeur", "to" => "Destinataire", "cc" => "En copie" }.freeze

  def contact_mail_position(email, address)
    CONTACT_MAIL_POSITIONS[email.position_of(address)]
  end

  # Sous le nom d'un nœud de la toile : « vous » ou « membre » pour un membre du projet, le rôle ou
  # l'organisation pour un contact
  def exchange_web_subtitle(participant)
    return participant.user == current_user ? "vous" : "membre" if participant.member?

    participant.contact.role.presence || participant.contact.organization.presence
  end

  def directory_organization_name(organization)
    organization.name || NO_ORGANIZATION
  end
end
