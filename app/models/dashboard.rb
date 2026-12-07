# Tableau de bord d'un projet (#152) : ses derniers mails rattachés avec l'état de lecture de leur fil par l'agent,
# le bloc « À surveiller » et le nombre de suggestions en attente.
#
#   dashboard = Dashboard.new(project, today: Date.current)
#   dashboard.recent_emails              # derniers mails rattachés, du plus récent au plus ancien
#   dashboard.reading_state(email)       # "read", "reading" ou "unread" (ProjectReading::STATES)
#   dashboard.next_deadline              # tâche ouverte dont la date à surveiller est la plus proche, ou nil
#   dashboard.late_tasks                 # tâches ouvertes en retard, la plus ancienne d'abord
#   dashboard.pending_suggestions_count  # suggestions à examiner, sur les mails encore rattachés
class Dashboard
  RECENT_EMAILS_LIMIT = 8

  attr_reader :project, :today

  def initialize(project, today:)
    @project = project
    @today = today
  end

  def recent_emails
    @recent_emails ||= project.emails.order(Arel.sql("emails.sent_at DESC NULLS LAST"), id: :desc)
                              .limit(RECENT_EMAILS_LIMIT).to_a
  end

  def emails?
    recent_emails.any?
  end

  def reading_state(email)
    reading.state_of(email)
  end

  # Action ouverte dont l'échéance est la plus proche, ou attente dont la réponse est attendue au plus tôt,
  # à partir d'aujourd'hui : une tâche en retard est dans late_tasks
  def next_deadline
    open_tasks.select { |task| task.deadline && task.deadline >= today }.min_by { |task| [task.deadline, task.id] }
  end

  def late_tasks
    open_tasks.select { |task| task.late?(today) }.sort_by { |task| [task.deadline, task.id] }
  end

  # Une suggestion portée par un mail retiré du projet n'est plus à examiner
  def pending_suggestions_count
    @pending_suggestions_count ||= project.suggestions.pending.where(email_id: project.emails.select("emails.id")).count
  end

  private

  def open_tasks
    @open_tasks ||= project.events.open_tasks.includes(:contact).to_a
  end

  def reading
    @reading ||= ProjectReading.new(project)
  end
end
