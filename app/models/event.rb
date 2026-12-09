class Event < ApplicationRecord
  KINDS = %w[event task].freeze
  STATUSES = %w[open done].freeze
  # Convention : une tâche dont le titre commence par « Attente : » est une attente envers
  # quelqu'un d'autre (statut « En attente ») ; les autres tâches sont des actions (« À faire »).
  WAITING_PREFIX = "Attente : ".freeze
  WAITING_PATTERN = /\Aattente\s*:\s*/i

  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true
  validate :label_present
  validate :contact_from_same_project

  before_validation :apply_waiting_choice

  scope :tasks, -> { where(kind: "task") }

  # Clé de comparaison d'un intitulé, sans accents, majuscules ni ponctuation : deux propositions de l'agent
  # de même clé désignent le même élément de la Timeline
  def self.title_key(title)
    I18n.transliterate(title.to_s).downcase.gsub(/[^a-z0-9]+/, " ").squish
  end

  # Élément de la liste qui ressemble à ce que propose l'agent : même type, et un intitulé identique ou qui
  # reprend l'autre en entier (« Signature du compromis » et « Signature du compromis de vente ») ; un
  # intitulé de moins de trois mots (« Rendez-vous ») est trop vague pour conclure
  def self.similar(events, kind:, title:)
    key = title_key(title)
    return if key.blank?

    events.find do |event|
      next false unless event.kind == kind

      other = title_key(event.title)
      shorter = [key, other].min_by(&:size)
      other == key || (shorter.split.size >= 3 && (other.include?(key) || key.include?(other)))
    end
  end

  # Élément de la liste qui est déjà ce que propose l'agent : même type, même intitulé et même date, ou une date
  # inconnue d'un côté (SuggestionBuilder ne le propose pas)
  def self.same(events, kind:, title:, on:)
    key = title_key(title)
    return if key.blank?

    events.find do |event|
      date = event.timeline_date
      event.kind == kind && title_key(event.title) == key && (on.nil? || date.nil? || date == on)
    end
  end

  # Date qui situe l'élément dans la Timeline : le début d'un événement, l'échéance d'une tâche
  def timeline_date
    kind == "event" ? starts_on : ends_on
  end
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

  # Date à surveiller d'une tâche : l'échéance d'une action, la date de réponse attendue d'une attente
  def deadline
    return unless task?

    waiting? ? ends_on : due_on
  end

  # Une tâche ouverte dont la date à surveiller est passée
  def late?(today)
    task? && !done? && deadline.present? && deadline < today
  end

  # Choix du formulaire d'ajout (« Action à faire » ou « Attente ») : pose ou retire le préfixe du titre
  def waiting=(value)
    @waiting_choice = ActiveModel::Type::Boolean.new.cast(value)
  end

  private

  def apply_waiting_choice
    return if @waiting_choice.nil?

    base = title.to_s.sub(WAITING_PATTERN, "").strip
    self.title = @waiting_choice ? "#{WAITING_PREFIX}#{base}" : base
  end

  # Un intitulé, préfixe « Attente : » mis à part
  def label_present
    errors.add(:title, :blank) if label.blank?
  end

  def contact_from_same_project
    errors.add(:contact, :invalid) if contact && contact.project_id != project_id
  end
end
