# Affichage de la Timeline : libellés, icônes et dates en français.
module TimelineHelper
  # Interlocuteurs proposés par « Modifier » sur chaque élément de la frise, calculés une fois par page
  def timeline_contact_options(project)
    @timeline_contact_options ||= project.contacts.order(:name).map do |contact|
      [[contact.name.presence || contact.address, contact.organization].compact_blank.join(" · "), contact.id]
    end
  end

  FAMILY_LABELS = { "mail" => "Mail", "event" => "Événement", "task" => "Tâche" }.freeze
  FAMILY_PLURALS = { "mail" => "Mails", "event" => "Événements", "task" => "Tâches" }.freeze
  FAMILY_ICONS = { "mail" => :mail, "event" => :calendar, "task" => :task }.freeze
  TASK_STATUSES = { "open" => "À faire", "done" => "Faite" }.freeze
  WAITING_STATUSES = { "open" => "En attente", "done" => "Reçue" }.freeze
  STATUS_FILTERS = { "open" => "En cours", "done" => "Terminées" }.freeze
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

  # Teinte d'une phase, la même pour sa barre, son étiquette de filtre et ses badges (ProjectsHelper#project_tone)
  def timeline_phase_color(timeline, phase)
    project_tone(timeline.phase_index(phase))
  end

  # Une colonne par file de phases, puis la frise
  def timeline_columns(timeline)
    ((["24px"] * timeline.lane_count) + ["minmax(0, 1fr)"]).join(" ")
  end

  # Intertitre de mois en vue calendrier, le plus récent en haut : au dernier jour de chaque mois, qui
  # ouvre le mois en descendant, et au jour le plus récent de la frise.
  def timeline_month_heading?(day, latest:)
    latest || day.date == day.date.end_of_month
  end

  def timeline_month(date)
    l(date, format: "%B %Y", locale: :fr).capitalize
  end

  def timeline_day_name(date)
    l(date, format: "%a", locale: :fr)
  end

  # Statuts d'un élément : « En cours », « En retard », puis le statut d'une tâche. Ils ne s'affichent plus
  # en badges (seule la phase en a un) mais restent dans la page pour les lecteurs d'écran.
  def timeline_badges(item, today:)
    badges = []
    badges << "En cours" if item.state == "ongoing" && !(item.family == "task" && item.record.waiting?)
    badges << "En retard" if timeline_late?(item, today: today)
    badges << task_status_label(item.record) if item.family == "task"
    badges
  end

  # « À faire » ou « Faite » pour une action, « En attente » ou « Reçue » pour une attente
  def task_status_label(task)
    labels = task.waiting? ? WAITING_STATUSES : TASK_STATUSES
    labels.fetch(task.done? ? "done" : "open")
  end

  # Statut d'une tâche pour le filtre : « open » (en cours, action ou attente) ou « done » (terminée)
  def timeline_task_status(item)
    return unless item.family == "task"

    item.record.done? ? "done" : "open"
  end

  # Texte sur lequel porte la recherche : titre, interlocuteur, phase, et pour un mail son expéditeur
  def timeline_search_text(item)
    record = item.record
    extra = item.family == "mail" ? [record.from_name, record.from_address] : [record.contact&.organization]
    [item.title, item.subtitle, item.phase, *extra].compact_blank.uniq.join(" ")
  end

  # Une tâche ouverte dont l'échéance (ou la réponse attendue) est passée
  def timeline_late?(item, today:)
    item.family == "task" && item.record.late?(today)
  end

  # Bandeau « À surveiller » (#175) : ce que la date veut dire, l'échéance d'une action ou la réponse attendue
  # d'une attente
  def timeline_deadline_label(task)
    task.waiting? ? "Réponse attendue" : "Échéance"
  end

  # « aujourd'hui », « demain », « dans 5 jours » ; « hier », « il y a 3 jours » pour une tâche en retard
  def timeline_days_from(date, today:)
    days = (date - today).to_i
    case days
    when 0 then "aujourd'hui"
    when 1 then "demain"
    when -1 then "hier"
    else days.positive? ? "dans #{days} jours" : "il y a #{-days} jours"
    end
  end
end
