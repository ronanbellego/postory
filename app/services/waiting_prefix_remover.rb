# Transforme les anciennes attentes en tâches simples : retire le préfixe « Attente : » de leur titre.
# Une attente était une tâche dont le titre commençait par « Attente : » ; ce type de tâche n'existe plus.
# Sa date de réponse attendue (ends_on) devient son échéance, sans autre changement.
class WaitingPrefixRemover
  PATTERN = /\Aattente\s*:\s*/i

  def initialize(scope = Event.tasks)
    @scope = scope
  end

  # Renvoie le nombre de tâches renommées
  def call
    @scope.where("title ILIKE ?", "attente%").count do |task|
      title = task.title.sub(PATTERN, "").strip
      next false if title == task.title || title.blank?

      task.update_columns(title: title, updated_at: Time.current)
    end
  end
end
