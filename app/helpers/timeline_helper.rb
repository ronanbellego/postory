# Affichage de la Timeline : libellés, icônes et dates en français.
module TimelineHelper
  FAMILY_LABELS = { "mail" => "Mail", "event" => "Événement", "task" => "Tâche" }.freeze
  FAMILY_PLURALS = { "mail" => "Mails", "event" => "Événements", "task" => "Tâches" }.freeze
  FAMILY_ICONS = { "mail" => :mail, "event" => :calendar, "task" => :task }.freeze
  TASK_STATUSES = { "open" => "À faire", "done" => "Faite" }.freeze

  def timeline_icon(item, size: 16)
    project_icon(FAMILY_ICONS.fetch(item.family), size: size)
  end

  # « 2 oct. » dans l'année en cours, « 15 janv. 2027 » sinon.
  def timeline_date(date, today:)
    format = date.year == today.year ? :timeline : :timeline_with_year
    l(date, format: format, locale: :fr)
  end

  def timeline_period(item, today:)
    start = timeline_date(item.date, today: today)
    return start unless item.end_date

    "#{start} → #{timeline_date(item.end_date, today: today)}"
  end

  def timeline_time(time)
    l(time, format: :hour, locale: :fr)
  end

  def timeline_long_date(date)
    l(date, format: :long, locale: :fr)
  end

  # Pastilles affichées à côté du titre : « En cours », puis le statut d'une tâche.
  def timeline_badges(item)
    badges = []
    badges << "En cours" if item.state == "ongoing"
    badges << TASK_STATUSES[item.status] if item.family == "task" && TASK_STATUSES.key?(item.status)
    badges
  end
end
