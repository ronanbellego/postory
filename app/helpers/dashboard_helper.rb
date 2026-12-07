# Tableau de bord d'un projet (#152) : libellés de l'état de lecture et des dates à surveiller
module DashboardHelper
  READING_STATES = { "read" => "Lu", "reading" => "En cours de lecture", "unread" => "À lire" }.freeze

  def dashboard_reading_label(state)
    READING_STATES.fetch(state)
  end

  # Ce que la date veut dire : l'échéance d'une action, la réponse attendue d'une attente
  def dashboard_deadline_label(task)
    task.waiting? ? "Réponse attendue" : "Échéance"
  end

  # « aujourd'hui », « demain », « dans 5 jours » ; « hier », « il y a 3 jours » pour une tâche en retard
  def dashboard_days_from(date, today:)
    days = (date - today).to_i
    case days
    when 0 then "aujourd'hui"
    when 1 then "demain"
    when -1 then "hier"
    else days.positive? ? "dans #{days} jours" : "il y a #{-days} jours"
    end
  end

  # Lien vers la tâche dans la Timeline, qui la place au centre et la met en évidence
  def dashboard_task_path(project, task)
    project_events_path(project, anchor: "timeline-task-#{task.id}")
  end
end
