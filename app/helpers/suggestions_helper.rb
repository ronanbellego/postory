# Libellés français des suggestions de l'agent, dans la fenêtre d'un mail (#137)
module SuggestionsHelper
  SUGGESTION_KINDS = { "event" => "Événement", "task" => "Tâche", "document" => "Pièce", "amount" => "Montant" }.freeze
  SUGGESTION_STATUSES = { "pending" => "À examiner", "accepted" => "Acceptée", "rejected" => "Refusée" }.freeze

  def suggestion_kind_label(suggestion)
    SUGGESTION_KINDS.fetch(suggestion.kind, suggestion.kind.humanize)
  end

  def suggestion_status_label(suggestion)
    SUGGESTION_STATUSES.fetch(suggestion.status, suggestion.status.humanize)
  end

  # L'intitulé corrigé par l'utilisateur (#40), sinon celui de l'agent ; pour une mise à jour (#230), celui de
  # l'élément existant
  def suggestion_title(suggestion)
    return suggestion_update_title(suggestion) if suggestion.update? && suggestion.event

    payload = suggestion.payload || {}
    corrected = suggestion.corrections["title"].presence
    corrected || payload["title"].presence || payload["label"].presence || payload["filename"].presence ||
      suggestion_kind_label(suggestion)
  end

  # Bouton d'acceptation, dans les mots de la vue qu'alimente la suggestion
  # Le bouton dit où va l'élément accepté : la Timeline, ou la Bibliothèque pour une pièce jointe au mail.
  # Une pièce seulement citée, sans fichier, n'a rien à classer : « Accepter ».
  def suggestion_accept_label(suggestion)
    if suggestion.update? then "Mettre à jour"
    elsif suggestion.view == "timeline" then "Ajouter à la Timeline"
    elsif suggestion.document then "Ajouter à la Bibliothèque"
    else "Accepter"
    end
  end

  # Message après « Tout accepter » (#41) : ce qui a été accepté ou validé (#249), et ce qui reste à corriger
  def suggestion_batch_notice(result, reviewed: 0)
    parts = [(if result.accepted.positive?
                pluralize(result.accepted, "suggestion acceptée", plural: "suggestions acceptées")
              end),
             (pluralize(reviewed, "élément validé", plural: "éléments validés") if reviewed.positive?)].compact
    accepted = parts.any? ? parts.join(" et ") : "Aucune suggestion acceptée"
    return "#{accepted}." if result.skipped.zero?

    rest = result.skipped > 1 ? "#{result.skipped} restent à corriger" : "1 reste à corriger"
    "#{accepted} ; #{rest} avec « Modifier »."
  end

  # Message affiché après l'acceptation : ce qui a changé dans le projet
  def suggestion_accepted_notice(suggestion)
    if suggestion.update?
      "« #{suggestion.event.title} » a été mise à jour dans la Timeline."
    elsif suggestion.view == "timeline"
      "« #{suggestion_title(suggestion)} » a été ajoutée à la Timeline."
    elsif suggestion.document
      "« #{suggestion.document.name} » a été classée dans la Bibliothèque."
    else
      "« #{suggestion_title(suggestion)} » a été acceptée."
    end
  end

  # Historique des décisions (#175) : quand la suggestion a été validée ou refusée, et ce qu'elle a changé.
  # La décision est la dernière modification d'une suggestion : updated_at en donne la date.
  # « le 8 déc. 2026 à 14 h 05 · ajoutée à la Timeline », « … · classée dans la Bibliothèque »
  def suggestion_decision(suggestion)
    time = suggestion.updated_at
    date = "le #{l(time.to_date, format: :timeline_with_year)} à #{l(time, format: :hour)}"
    [date, suggestion_outcome(suggestion)].compact.join(" · ")
  end

  # Ce qu'une suggestion acceptée a changé dans le projet, ou nil ; « modifiée puis … » si l'utilisateur l'a
  # corrigée avant de l'accepter (#40)
  def suggestion_outcome(suggestion)
    return unless suggestion.status == "accepted"

    outcome = if suggestion.update? then "mise à jour dans la Timeline"
              elsif suggestion.view == "timeline" then "ajoutée à la Timeline"
              elsif suggestion.document_id then "classée dans la Bibliothèque"
              end
    suggestion.corrections.present? && outcome ? "modifiée puis #{outcome}" : outcome
  end

  # Une date ISO de l'agent (« 2026-10-20 ») en date française (« 20 octobre 2026 ») ; laissée telle quelle sinon
  def suggestion_date(value)
    l(Date.iso8601(value.to_s), format: :long)
  rescue Date::Error
    value
  end

  # Une suggestion sous son mail dans la Timeline, dans les mots de la vue qu'elle alimente :
  # [nature, intitulé, précision]. Une tâche est « À faire », comme dans la frise. Une mise à jour (#230) donne
  # les changements, l'ancienne valeur barrée.
  def suggestion_line(suggestion, today:)
    payload = suggestion.payload || {}
    return suggestion_update_line(suggestion, today) if suggestion.update? && suggestion.event

    case suggestion.kind
    when "event" then suggestion_event_line(suggestion, payload, today)
    when "task" then suggestion_task_line(suggestion, payload, today)
    else
      ["Pièce citée", payload["filename"].presence || suggestion_title(suggestion), payload["document_type"].presence]
    end
  end

  private

  def suggestion_update_title(suggestion)
    suggestion.corrections["title"].presence || suggestion.event.title
  end

  def suggestion_update_line(suggestion, today)
    parts = event_change_parts(suggestion.event, suggestion.proposed_changes, today:)
    ["Mise à jour", suggestion_title(suggestion), safe_join(parts, " · ")]
  end

  def suggestion_event_line(suggestion, payload, today)
    starts = suggestion_payload_date(payload["starts_at"] || payload["due_at"], today)
    ends = suggestion_payload_date(payload["ends_at"], today)
    period = ends && starts ? "#{starts} → #{ends}" : starts
    [TimelineHelper::FAMILY_LABELS.fetch("event"), suggestion_title(suggestion), period]
  end

  def suggestion_task_line(suggestion, payload, today)
    due = suggestion_payload_date(payload["due_at"], today)
    [TimelineHelper::TASK_STATUSES.fetch("open"), suggestion_title(suggestion), due && "échéance #{due}"]
  end

  # Une date ISO de l'agent (« 2026-12-12 » ou « 2026-12-12T10:00 ») au format de la Timeline (« 12 déc. »)
  def suggestion_payload_date(value, today)
    return if value.blank?

    timeline_date(Date.iso8601(value.to_s[0, 10]), today:)
  rescue Date::Error
    value.to_s
  end
end
