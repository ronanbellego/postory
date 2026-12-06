class ProjectEmail < ApplicationRecord
  # Origine du rattachement : un libellé Gmail associé au projet, ou un fichier .eml importé à la main.
  # La synchronisation Gmail ne retire jamais un mail importé en fichier.
  SOURCES = %w[label file].freeze

  belongs_to :project
  belongs_to :email
  belongs_to :added_by, class_name: "User", optional: true, inverse_of: :added_project_emails

  validates :email_id, uniqueness: { scope: :project_id }
  validates :source, inclusion: { in: SOURCES }

  # Rattachements en vigueur : pas retirés à la main par « Retirer de ce projet »
  scope :active, -> { where(removed_at: nil) }

  after_create :extract_contacts
  after_create :request_automatic_analysis

  private

  def extract_contacts
    ContactExtractor.new(project, email).call
  end

  def request_automatic_analysis
    email.with_lock do
      return if email.email_analyses.exists?

      enqueue_automatic_analysis
    end
  rescue Ai::AnalysisRequester::EnqueueError => e
    log_analysis_enqueue_error(e)
  end

  def enqueue_automatic_analysis
    Ai::AnalysisRequester.new(
      email: email,
      trigger_source: "automatic"
    ).call
  end

  def log_analysis_enqueue_error(error)
    Rails.logger.error(
      "[ProjectEmail] Automatic analysis could not be enqueued for email #{email_id}: #{error.message}"
    )
  end
end
