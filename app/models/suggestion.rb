class Suggestion < ApplicationRecord
  KINDS = %w[event task document amount].freeze
  STATUSES = %w[pending accepted rejected].freeze
  SOURCE_TYPES = %w[metadata body attachment combined].freeze

  belongs_to :email, inverse_of: :suggestions
  belongs_to :email_analysis, inverse_of: :suggestions
  belongs_to :project, optional: true
  belongs_to :document, optional: true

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
