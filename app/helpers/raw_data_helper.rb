# Libellés des données brutes d'un projet (#19)
module RawDataHelper
  RAW_FILTERS = {
    "all" => "Tous les mails", "pieces" => "Avec pièces jointes", "amounts" => "Avec montants",
    "suggestions" => "Avec suggestions", "removed" => "Retirés du projet"
  }.freeze

  RAW_EMPTY = {
    "all" => "Aucun mail n'est rattaché à ce projet pour le moment.",
    "pieces" => "Aucun mail du projet n'a de pièce jointe.",
    "amounts" => "L'agent n'a repéré de montant dans aucun mail du projet.",
    "suggestions" => "Aucune suggestion de l'agent n'attend d'être examinée.",
    "removed" => "Aucun mail n'a été retiré de ce projet."
  }.freeze

  # Éléments repérés par l'agent : singulier et pluriel
  RAW_ELEMENTS = {
    "participants" => %w[personne personnes], "events" => %w[événement événements],
    "deadlines" => %w[échéance échéances], "tasks" => %w[tâche tâches], "amounts" => %w[montant montants],
    "decisions" => %w[décision décisions], "documents" => ["pièce citée", "pièces citées"],
    "project_updates" => ["point d'avancement", "points d'avancement"],
    "open_questions" => ["question ouverte", "questions ouvertes"]
  }.freeze

  # État des suggestions d'un mail (RawData::SUGGESTION_STATES)
  RAW_SUGGESTION_STATES = {
    "pending" => "À traiter", "accepted" => "Validé", "rejected" => "Refusé", "partial" => "Partiellement validé"
  }.freeze

  RAW_ORIGINS = { "label" => "Libellé Gmail", "file" => "Fichier .eml" }.freeze

  def raw_filter_label(filter)
    RAW_FILTERS.fetch(filter)
  end

  def raw_empty_message(filter)
    RAW_EMPTY.fetch(filter)
  end

  # « 2 montants »
  def raw_element_label(type, count)
    singular, plural = RAW_ELEMENTS.fetch(type) { [type, type] }
    "#{count} #{count == 1 ? singular : plural}"
  end

  def raw_suggestion_state_label(state)
    RAW_SUGGESTION_STATES.fetch(state)
  end

  def raw_origin_label(source)
    RAW_ORIGINS.fetch(source.to_s, "—")
  end

  # « 17 oct. 2026 », ou un tiret pour un mail sans date
  def raw_date(time)
    time ? l(time.to_date, format: :timeline_with_year) : "—"
  end

  # Nom d'une pièce jointe, suivi de son statut tant qu'elle n'est pas dans la Bibliothèque (#172)
  def raw_piece_name(piece)
    name = piece.name.presence || "Pièce sans nom"
    case piece.status
    when "pending" then "#{name} (à valider)"
    when "rejected" then "#{name} (refusée)"
    else name
    end
  end
end
