# Affichage de la Timeline : libellés, icônes et dates en français.
module TimelineHelper
  FAMILY_LABELS = { "mail" => "Mail", "event" => "Événement", "task" => "Tâche" }.freeze
  FAMILY_PLURALS = { "mail" => "Mails", "event" => "Événements", "task" => "Tâches" }.freeze
  FAMILY_ICONS = { "mail" => :mail, "event" => :calendar, "task" => :task }.freeze
  TASK_STATUSES = { "open" => "À faire", "done" => "Faite" }.freeze
  PHASE_COLOR_COUNT = 5 # couleurs définies dans components/_timeline.scss
  VIEWS = { "condensed" => "Condensée", "calendar" => "Calendrier" }.freeze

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

  # Classe de couleur d'une phase (tl-c0 à tl-c4), la même pour sa barre, sa pastille et ses badges
  def timeline_phase_color(timeline, phase)
    "tl-c#{timeline.phase_index(phase) % PHASE_COLOR_COUNT}"
  end

  # Une colonne par file de phases, puis la frise
  def timeline_columns(timeline)
    ((["24px"] * timeline.lane_count) + ["minmax(0, 1fr)"]).join(" ")
  end

  # Intertitre de mois en vue calendrier : au premier jour du mois (ordre croissant)
  # et au dernier (ordre décroissant), ainsi qu'aux extrémités de la frise.
  def timeline_month_markers(day, first:, last:)
    markers = []
    markers << "start" if first || day.date.day == 1
    markers << "end" if last || day.date == day.date.end_of_month
    markers
  end

  def timeline_month(date)
    l(date, format: "%B %Y", locale: :fr).capitalize
  end

  def timeline_day_name(date)
    l(date, format: "%a", locale: :fr)
  end

  # Pastilles affichées à côté du titre : « En cours », puis le statut d'une tâche.
  def timeline_badges(item)
    badges = []
    badges << "En cours" if item.state == "ongoing"
    badges << TASK_STATUSES[item.status] if item.family == "task" && TASK_STATUSES.key?(item.status)
    badges
  end
end
