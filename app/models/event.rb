class Event < ApplicationRecord
  KINDS = %w[event task].freeze
  STATUSES = %w[open done].freeze

  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true
  # Suivi des modifications (#230) : création, modifications à la main ou par une suggestion acceptée
  has_many :event_changes, -> { order(:created_at, :id) }, dependent: :delete_all, inverse_of: :event
  has_many :suggestions, dependent: :nullify

  # Champs dont les modifications apparaissent dans le suivi
  TRACKED_FIELDS = %w[title starts_on ends_on status phase contact_id].freeze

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

  # Enregistre l'événement et note dans son suivi sa création ou ses modifications (#230).
  # Rien n'est noté quand aucun champ suivi ne change.
  def save_with_history!(by: nil, suggestion: nil, email: nil)
    creating = new_record?
    changes = tracked_changes
    transaction do
      save!
      if creating || changes.any?
        event_changes.create!(action: creating ? "created" : "updated", field_changes: creating ? {} : changes,
                              user: by, suggestion:, email:)
      end
    end
    self
  end

  def update_with_history!(attributes, by: nil, suggestion: nil, email: nil)
    assign_attributes(attributes)
    save_with_history!(by:, suggestion:, email:)
  end

  # Intitulé ramené à l'essentiel pour comparer deux éléments : sans accents, casse ni ponctuation
  def self.title_key(title)
    ActiveSupport::Inflector.transliterate(title.to_s).downcase.gsub(/[^a-z0-9]+/, " ").squish
  end

  # Deux intitulés désignent le même élément : identiques une fois simplifiés, ou l'un contenu dans l'autre
  # quand le plus court compte au moins trois mots
  def self.similar_titles?(first, second)
    a = title_key(first)
    b = title_key(second)
    return false if a.blank? || b.blank?
    return true if a == b

    shorter, longer = [a, b].sort_by(&:length)
    shorter.split.size >= 3 && " #{longer} ".include?(" #{shorter} ")
  end

  private

  def tracked_changes
    changes_to_save.slice(*TRACKED_FIELDS).transform_values { |values| values.map { |value| value&.to_s } }
  end

  def contact_from_same_project
    errors.add(:contact, :invalid) if contact && contact.project_id != project_id
  end
end
