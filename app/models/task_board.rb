# Blocs « À faire » et « En attente » de la Timeline : les tâches ouvertes d'un projet.
#
#   board = TaskBoard.new(project, today: Date.current)
#   board.actions   # ce que l'utilisateur doit faire, par échéance (retards en tête, sans échéance à la fin)
#   board.waitings  # ce qu'il attend des autres, les demandes les plus anciennes en tête
#
# Une tâche faite quitte son bloc mais reste sur la frise de la Timeline.
class TaskBoard
  attr_reader :today

  def initialize(project, today: Date.current)
    @project = project
    @today = today
  end

  def actions
    @actions ||= open_tasks.select(&:action?).sort_by { |task| order_key(task.due_on, task) }
  end

  def waitings
    @waitings ||= open_tasks.select(&:waiting?).sort_by { |task| order_key(task.starts_on, task) }
  end

  # Nombre de jours de retard d'une action (0 si elle n'est pas en retard)
  def days_late(task)
    task.due_on && task.due_on < today ? (today - task.due_on).to_i : 0
  end

  # Nombre de jours depuis la demande, pour une attente
  def days_waiting(task)
    task.starts_on && (today - task.starts_on).to_i
  end

  private

  def open_tasks
    @open_tasks ||= @project.events.open_tasks.includes(:contact).to_a
  end

  # Les éléments datés d'abord, du plus ancien au plus récent, puis les autres par titre
  def order_key(date, task)
    [date ? 0 : 1, date || today, task.label.to_s]
  end
end
