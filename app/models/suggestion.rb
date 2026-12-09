class Suggestion < ApplicationRecord
  KINDS = %w[event task document amount].freeze
  STATUSES = %w[pending accepted rejected].freeze
  SOURCE_TYPES = %w[metadata body attachment combined].freeze
  # Vue native qu'alimente chaque type de suggestion (#152). Un montant n'a pas encore de vue (Budget, V3).
  VIEWS = { "event" => "timeline", "task" => "timeline", "document" => "library" }.freeze

  # Champs qui font l'identité d'une proposition (#148). La description, l'urgence, l'extrait, la source et la
  # confiance varient d'une lecture à l'autre du même fil : ils n'entrent pas dans l'empreinte.
  IDENTITY_KEYS = %w[title starts_at ends_at due_at status label amount currency amount_type payment_status
                     filename document_type].freeze

  # Empreinte d'une proposition : la même tâche relue dans un nouveau mail du fil garde la même empreinte
  def self.fingerprint_for(kind, payload)
    identity = payload.to_h.stringify_keys.slice(*IDENTITY_KEYS).sort.to_h do |key, value|
      [key, value.is_a?(String) ? value.squish.downcase : value]
    end
    Digest::SHA256.hexdigest("#{kind}:#{JSON.generate(identity)}")
  end

  # Type de source (SOURCE_TYPES) d'après la source libre donnée par l'agent (« email_body », « attachment »…)
  def self.source_type_for(source)
    value = source.to_s.downcase
    return "metadata" if value.include?("metadata")
    return "attachment" if value.include?("attachment") || value.include?("document")
    return "body" if value.include?("body") || value.include?("email")

    "combined"
  end

  # Date que la suggestion donnerait à l'élément de la Timeline (comme Ai::SuggestionAcceptor) : le début d'un
  # événement, l'échéance d'une tâche ; nil sans date lisible
  def self.proposed_date(kind, payload)
    value = kind == "event" ? payload["starts_at"] : payload["due_at"]
    Date.iso8601(value.to_s[0, 10]) if value.present?
  rescue Date::Error
    nil
  end

  belongs_to :email, inverse_of: :suggestions
  belongs_to :email_analysis, inverse_of: :suggestions
  belongs_to :project, optional: true
  belongs_to :document, optional: true

  scope :pending, -> { where(status: "pending") }
  # Suggestions validées ou refusées : l'historique des décisions d'un mail (#175)
  scope :decided, -> { where(status: %w[accepted rejected]) }
  # Suggestions en attente qui alimentent une vue : celles que l'utilisateur peut examiner
  scope :to_examine, -> { pending.where(kind: VIEWS.keys) }

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }
  validates :source_type, inclusion: { in: SOURCE_TYPES }

  validates :fingerprint,
            presence: true,
            uniqueness: { scope: :email_analysis_id }

  validates :confidence,
            numericality: {
              greater_than_or_equal_to: 0,
              less_than_or_equal_to: 1
            },
            allow_nil: true

  validate :document_belongs_to_project
  validate :email_matches_analysis

  # "timeline", "library", ou nil pour un montant
  def view
    VIEWS[kind]
  end

  # Événement ou tâche déjà dans la Timeline qui ressemble à cette suggestion, parmi les événements donnés
  def similar_event(events)
    return unless view == "timeline"

    Event.similar(events, kind:, title: payload["title"])
  end

  private

  def document_belongs_to_project
    return unless document

    if project_id.blank?
      errors.add(:project, "doit être renseigné lorsqu'un document est associé")
    elsif document.project_id != project_id
      errors.add(:document, "doit appartenir au projet associé")
    end
  end

  def email_matches_analysis
    return unless email && email_analysis
    return if email_analysis.email_id == email_id

    errors.add(:email, "doit correspondre à l'analyse")
  end
end
