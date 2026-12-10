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

  belongs_to :email, inverse_of: :suggestions
  belongs_to :email_analysis, inverse_of: :suggestions
  belongs_to :project, optional: true
  belongs_to :document, optional: true
  # Élément de la Timeline que la suggestion met à jour (#230) : vide pour une création
  belongs_to :event, optional: true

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

  # Date de l'agent illisible (« fin du mois »)
  class InvalidDate < ArgumentError
    attr_reader :value

    def initialize(value)
      @value = value
      super("La date « #{value} » est invalide.")
    end
  end

  # "timeline", "library", ou nil pour un montant
  def view
    VIEWS[kind]
  end

  # « Modifier » (#40) : un événement, une tâche ou une pièce jointe au mail. Une pièce seulement citée ou un
  # montant n'ont rien à enregistrer.
  def editable?
    status == "pending" && (view == "timeline" || document.present?)
  end

  # Mise à jour d'un élément existant de la Timeline plutôt qu'un ajout (#230)
  def update? = event_id.present?

  # Changements proposés à l'élément existant : { "ends_on" => ["2027-01-15", "2027-01-22"] }
  def proposed_changes = payload.to_h.fetch("changes", {})

  # Corrections saisies par l'utilisateur avant d'accepter (#40) : { "title" => …, "ends_on" => … }
  def corrections
    payload.to_h.fetch("corrections", {})
  end

  # L'événement ou la tâche que la suggestion ajoute à la Timeline, prérempli par ce que l'agent a lu, sans
  # l'enregistrer : l'acceptation et le formulaire « Modifier » partent du même brouillon (#40). Une date
  # illisible lève InvalidDate ; avec strict: false, le champ reste vide, à compléter dans le formulaire.
  def draft_event(project, strict: true)
    return updated_event if update?

    dates = if kind == "event"
              { starts_on: payload_date("starts_at", strict:), ends_on: payload_date("ends_at", strict:) }
            else
              { ends_on: payload_date("due_at", strict:) }
            end
    project.events.new(email:, kind:, title: payload["title"], status: draft_task_status,
                       phase: proposed_phase(project.phase_names), **dates)
  end

  # Phase proposée par l'agent pour un événement ou une tâche (#197), nil sinon. Une phase déjà utilisée dans le
  # projet (phases) garde son écriture exacte, même si l'agent en change les majuscules.
  def proposed_phase(phases)
    phase = payload.to_h["phase"].to_s.squish.presence
    return unless phase && view == "timeline"

    phases.find { |name| name.casecmp?(phase) } || phase
  end

  # La pièce jointe classée comme l'agent la décrit : son étiquette, si elle n'en a pas et que le type donné par
  # l'agent en contient une connue, et sa note, si elle n'en a pas (#175). Rien n'est enregistré.
  def draft_document
    document.tag = Document.known_tag(payload["document_type"]) if document.tag.blank?
    document.note = payload["description"] if document.note.blank?
    document
  end

  private

  # L'élément existant avec les changements proposés, sans l'enregistrer
  def updated_event
    event.assign_attributes(proposed_changes.transform_values(&:last))
    event
  end

  def draft_task_status
    return unless kind == "task"

    payload["status"] == "completed" ? "done" : "open"
  end

  def payload_date(field, strict:)
    value = payload[field]
    return if value.blank?

    date = Time.zone.parse(value.to_s)
    raise ArgumentError if date.nil?

    date.to_date
  rescue ArgumentError, TypeError
    raise InvalidDate, value if strict
  end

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
