class Event < ApplicationRecord
  KINDS = %w[event task].freeze
  STATUSES = %w[open done].freeze
  # Convention : une tâche dont le titre commence par « Attente : » est une attente envers
  # quelqu'un d'autre (bloc « En attente ») ; les autres tâches sont des actions (bloc « À faire »).
  WAITING_PREFIX = "Attente : ".freeze
  WAITING_PATTERN = /\Aattente\s*:\s*/i

  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true

  scope :tasks, -> { where(kind: "task") }
  # Une tâche sans statut est considérée comme ouverte
  scope :open_tasks, -> { tasks.where(status: [nil, "open"]) }

  def task?
    kind == "task"
  end

  def waiting?
    task? && title.to_s.match?(WAITING_PATTERN)
  end

  def action?
    task? && !waiting?
  end

  def done?
    status == "done"
  end

  # Titre affiché, sans le préfixe « Attente : »
  def label
    waiting? ? title.sub(WAITING_PATTERN, "") : title
  end

  # Échéance d'une action ; pour une attente, starts_on est la date de la demande
  def due_on
    ends_on || starts_on
  end
end
