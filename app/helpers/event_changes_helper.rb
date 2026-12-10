# Changements d'un événement ou d'une tâche (#230), proposés par une suggestion de mise à jour ou notés dans le
# suivi : « échéance 15 janv. → 22 janv. », l'ancienne valeur barrée
module EventChangesHelper
  FIELD_LABELS = { "title" => "intitulé", "starts_on" => "début", "ends_on" => "fin", "status" => "statut",
                   "phase" => "phase", "contact_id" => "interlocuteur" }.freeze

  # Une ligne par champ modifié
  def event_change_parts(event, field_changes, today: Date.current)
    field_changes.to_h.map do |field, (before, after)|
      label = field == "ends_on" && event.task? ? "échéance" : FIELD_LABELS.fetch(field, field)
      old_value = event_change_value(event, field, before, today)
      safe_join([label, " ", (tag.del(old_value) if before.present?), (" → " if before.present?),
                 event_change_value(event, field, after, today)].compact)
    end
  end

  # « Créée par Pauline », « Modifiée par l'agent, acceptée par Pauline »
  def event_change_author(change)
    verb = change.created? ? "Ajoutée" : "Modifiée"
    user = change.user && (change.user.first_name.presence || change.user.email)
    if change.suggestion_id
      [verb, " par l'agent", (", acceptée par #{user}" if user)].compact.join
    else
      [verb, (" par #{user}" if user)].compact.join
    end
  end

  def event_change_date(change)
    "le #{l(change.created_at.to_date, format: :timeline_with_year)} à #{l(change.created_at, format: :hour)}"
  end

  private

  def event_change_value(event, field, value, today)
    return "—" if value.blank?

    case field
    when "starts_on", "ends_on" then timeline_date(Date.iso8601(value.to_s), today:)
    when "status" then TimelineHelper::TASK_STATUSES.fetch(value, value)
    when "contact_id" then event.project.contacts.find_by(id: value)&.name || "—"
    else value.to_s
    end
  rescue Date::Error
    value.to_s
  end
end
