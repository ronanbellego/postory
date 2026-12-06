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
end
