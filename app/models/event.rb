class Event < ApplicationRecord
  KINDS = %w[event task].freeze
  STATUSES = %w[open done].freeze

  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true

  # Une phase vide n'en est pas une : « Sans phase » dans la Timeline
  normalizes :phase, with: ->(phase) { phase.squish.presence }

  validates :kind, inclusion: { in: KINDS }
  validates :title, presence: true
  validates :status, inclusion: { in: STATUSES }, allow_nil: true
  validate :contact_from_same_project

  scope :tasks, -> { where(kind: "task") }
  # Une tâche sans statut est considérée comme ouverte
  scope :open_tasks, -> { tasks.where(status: [nil, "open"]) }

  def task?
    kind == "task"
  end

  def done?
    status == "done"
  end

  # Échéance d'une tâche : sa date de fin, à défaut sa date de début
  def due_on
    ends_on || starts_on
  end

  # Date à surveiller d'une tâche : son échéance
  def deadline
    due_on if task?
  end

  # Une tâche ouverte dont l'échéance est passée
  def late?(today)
    task? && !done? && deadline.present? && deadline < today
  end

  private

  def contact_from_same_project
    errors.add(:contact, :invalid) if contact && contact.project_id != project_id
  end
end
