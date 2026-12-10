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

  # Initiales de l'avatar d'une personne de la toile (#203) : « Claire Dubois » → « CD », « Léa » → « L »
  def exchange_web_initials(participant)
    words = participant.name.to_s.split(/[\s@.-]+/).compact_blank
    words.first(2).map { |word| word[0] }.join.upcase.presence || "?"
  end

  ExchangeWebCurve = Data.define(:path, :label_x, :label_y)

  # Trait courbe entre deux personnes (#203) : une courbe de Bézier dont le point de contrôle s'écarte du milieu
  # du trait, toujours du même côté ; le nombre de mails se pose au milieu de la courbe. En % de la toile.
  def exchange_web_curve(link)
    # Le trait part du centre : toutes les courbes tournent dans le même sens autour de lui
    from, to = link.target.center? ? [link.target, link.source] : [link.source, link.target]
    x1, y1, x2, y2 = [from.x, from.y, to.x, to.y] # rubocop:disable Style/ParallelAssignment
    bend = 0.18
    cx = ((x1 + x2) / 2.0) - ((y2 - y1) * bend)
    cy = ((y1 + y2) / 2.0) + ((x2 - x1) * bend)
    ExchangeWebCurve.new(path: "M #{x1} #{y1} Q #{cx.round(2)} #{cy.round(2)} #{x2} #{y2}",
                         label_x: ((x1 + (2 * cx) + x2) / 4.0).round(2),
                         label_y: ((y1 + (2 * cy) + y2) / 4.0).round(2))
  end

  # Teinte d'un trait : celle de l'organisation du contact relié (de l'autre bout que le centre)
  def exchange_web_link_tone(link, tones)
    participant = (link.source.center? ? link.target : link.source).participant
    participant = link.target.participant if participant.contact.nil? && link.target.participant.contact
    tones[participant.contact&.organization.presence]
  end

  def directory_organization_name(organization)
    organization.name || NO_ORGANIZATION
  end

  # Teinte de chaque organisation nommée, dans l'ordre de ses étiquettes de filtre (ProjectsHelper#project_tones) :
  # la même sur son étiquette, ses lignes et ses nœuds de la toile. « Autres interlocuteurs » n'en a pas.
  def directory_organization_tones(directory)
    project_tones(directory.organizations.filter_map(&:name))
  end
end
