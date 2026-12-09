# Tableau de bord d'un projet (#152, #175, #172) : libellés de l'état de lecture, et ce qu'un mail apporte, dit
# avec les mots de la vue qu'il alimente (Timeline, Bibliothèque, Annuaire).
module DashboardHelper
  READING_STATES = { "read" => "Lu", "reading" => "En cours de lecture", "unread" => "À lire" }.freeze

  # Nom et icône de chaque vue, ceux de ses onglets
  VIEWS = {
    "timeline" => { label: "Timeline", icon: :timeline },
    "library" => { label: "Bibliothèque", icon: :library },
    "directory" => { label: "Annuaire", icon: :directory }
  }.freeze

  def dashboard_reading_label(state)
    READING_STATES.fetch(state)
  end

  def dashboard_view(view)
    VIEWS.fetch(view)
  end

  # Une suggestion dans les mots de sa vue : [nature, intitulé, précision]. Une tâche est « À faire » ou
  # « En attente » comme dans la Timeline, avec son échéance ou la réponse attendue.
  def dashboard_suggestion_line(suggestion, today:)
    payload = suggestion.payload || {}
    case suggestion.kind
    when "event" then dashboard_event_line(suggestion, payload, today)
    when "task" then dashboard_task_line(suggestion, payload, today)
    else
      ["Pièce citée", payload["filename"].presence || suggestion_title(suggestion), payload["document_type"].presence]
    end
  end

  # Pièce jointe du mail : [nature, nom, type de fichier]. En attente (#172), c'est une « Pièce jointe » ou une
  # « Nouvelle version » à valider ; acceptée, elle est « ajoutée » à la Bibliothèque.
  def dashboard_piece_line(document)
    nature = if document.pending?
               document.original_id ? "Nouvelle version" : "Pièce jointe"
             else
               document.original_id ? "Version ajoutée" : "Pièce ajoutée"
             end
    [nature, document.name, (library_label("file_type", document.file_type) if document.file_type.present?)]
  end

  # Contact tiré des en-têtes, en attente : [nature, nom, rôle et organisation]
  def dashboard_contact_line(contact)
    ["Nouveau contact", contact.display_name, [contact.role, contact.organization].compact_blank.join(" · ").presence]
  end

  private

  def dashboard_event_line(suggestion, payload, today)
    starts = dashboard_payload_date(payload["starts_at"] || payload["due_at"], today)
    ends = dashboard_payload_date(payload["ends_at"], today)
    period = ends && starts ? "#{starts} → #{ends}" : starts
    [TimelineHelper::FAMILY_LABELS.fetch("event"), suggestion_title(suggestion), period]
  end

  def dashboard_task_line(suggestion, payload, today)
    task = Event.new(kind: "task", title: suggestion_title(suggestion))
    status = (task.waiting? ? TimelineHelper::WAITING_STATUSES : TimelineHelper::TASK_STATUSES).fetch("open")
    due = dashboard_payload_date(payload["due_at"], today)
    [status, task.label, due && "#{timeline_deadline_label(task).downcase} #{due}"]
  end

  # Une date ISO de l'agent (« 2026-12-12 » ou « 2026-12-12T10:00 ») au format de la Timeline (« 12 déc. »)
  def dashboard_payload_date(value, today)
    return if value.blank?

    timeline_date(Date.iso8601(value.to_s[0, 10]), today:)
  rescue Date::Error
    value.to_s
  end
end
