# Affichage de l'Annuaire
module DirectoryHelper
  # Libellé de la carte des contacts sans organisation
  NO_ORGANIZATION = "Autres interlocuteurs".freeze

  def directory_count(count, singular, plural = "#{singular}s")
    "#{count} #{count > 1 ? plural : singular}"
  end

  # « 24 nov. », ou « 24 nov. 2025 » hors de l'année en cours ; un tiret sans échange
  def directory_date(time)
    return "—" unless time

    date = time.to_date
    l(date, format: date.year == Date.current.year ? :timeline : :timeline_with_year)
  end

  def directory_organization_name(organization)
    organization.name || NO_ORGANIZATION
  end
end
