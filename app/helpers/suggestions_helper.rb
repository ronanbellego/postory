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

  # Bouton d'acceptation, dans les mots de la vue qu'alimente la suggestion
  def suggestion_accept_label(suggestion)
    suggestion.view == "timeline" ? "Ajouter à la Timeline" : "Accepter"
  end

  # Message affiché après l'acceptation : ce qui a changé dans le projet
  def suggestion_accepted_notice(suggestion)
    if suggestion.view == "timeline"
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

  # Ce qu'une suggestion acceptée a changé dans le projet, ou nil
  def suggestion_outcome(suggestion)
    return unless suggestion.status == "accepted"

    if suggestion.view == "timeline" then "ajoutée à la Timeline"
    elsif suggestion.document_id then "classée dans la Bibliothèque"
    end
  end

  # Événement ou tâche déjà dans la Timeline qui ressemble à une suggestion à examiner (#172), ou nil : l'agent
  # reformule parfois ce qui y est déjà (« Signature du compromis de vente » pour « Signature du compromis »)
  def suggestion_similar_event(suggestion)
    return unless suggestion.status == "pending" && suggestion.project_id

    @suggestion_events ||= {}
    events = @suggestion_events[suggestion.project_id] ||= Event.where(project_id: suggestion.project_id).to_a
    suggestion.similar_event(events)
  end

  # Lien vers cet élément dans la Timeline, qui le place au centre et le met en évidence
  def suggestion_similar_event_link(suggestion, project)
    event = suggestion_similar_event(suggestion)
    return unless event

    link = link_to("« #{event.label} »", project_events_path(project, anchor: "timeline-#{event.kind}-#{event.id}"),
                   data: { turbo_frame: "_top" })
    safe_join(["Déjà dans la Timeline : ", link])
  end

  # Une date ISO de l'agent (« 2026-10-20 ») en date française (« 20 octobre 2026 ») ; laissée telle quelle sinon
  def suggestion_date(value)
    l(Date.iso8601(value.to_s), format: :long)
  rescue Date::Error
    value
  end
end
