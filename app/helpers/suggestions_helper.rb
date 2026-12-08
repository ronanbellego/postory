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

  def suggestion_title(suggestion)
    payload = suggestion.payload || {}
    payload["title"].presence || payload["label"].presence || payload["filename"].presence ||
      suggestion_kind_label(suggestion)
  end

  # Une date ISO de l'agent (« 2026-10-20 ») en date française (« 20 octobre 2026 ») ; laissée telle quelle sinon
  def suggestion_date(value)
    l(Date.iso8601(value.to_s), format: :long)
  rescue Date::Error
    value
  end

  # Une suggestion sous son mail dans la Timeline, dans les mots de la vue qu'elle alimente :
  # [nature, intitulé, précision]. Une tâche est « À faire » ou « En attente » comme dans la frise.
  def suggestion_line(suggestion, today:)
    payload = suggestion.payload || {}
    case suggestion.kind
    when "event" then suggestion_event_line(suggestion, payload, today)
    when "task" then suggestion_task_line(suggestion, payload, today)
    else
      ["Pièce citée", payload["filename"].presence || suggestion_title(suggestion), payload["document_type"].presence]
    end
  end

  private

  def suggestion_event_line(suggestion, payload, today)
    starts = suggestion_payload_date(payload["starts_at"] || payload["due_at"], today)
    ends = suggestion_payload_date(payload["ends_at"], today)
    period = ends && starts ? "#{starts} → #{ends}" : starts
    [TimelineHelper::FAMILY_LABELS.fetch("event"), suggestion_title(suggestion), period]
  end

  def suggestion_task_line(suggestion, payload, today)
    task = Event.new(kind: "task", title: suggestion_title(suggestion))
    status = (task.waiting? ? TimelineHelper::WAITING_STATUSES : TimelineHelper::TASK_STATUSES).fetch("open")
    due = suggestion_payload_date(payload["due_at"], today)
    [status, task.label, due && "#{task.waiting? ? 'réponse attendue' : 'échéance'} #{due}"]
  end

  # Une date ISO de l'agent (« 2026-12-12 » ou « 2026-12-12T10:00 ») au format de la Timeline (« 12 déc. »)
  def suggestion_payload_date(value, today)
    return if value.blank?

    timeline_date(Date.iso8601(value.to_s[0, 10]), today:)
  rescue Date::Error
    value.to_s
  end
end
