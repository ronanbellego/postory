class EmailAnalysis < ApplicationRecord
  TRIGGER_SOURCES = %w[automatic manual].freeze
  STATUSES = %w[queued running completed failed].freeze

  belongs_to :email, inverse_of: :email_analyses
  # Projet qui a servi de contexte (#148) : ses suggestions lui appartiennent
  belongs_to :project, optional: true

  belongs_to :requested_by,
             class_name: "User",
             optional: true,
             inverse_of: :requested_email_analyses

  has_many :suggestions,
           dependent: :destroy,
           inverse_of: :email_analysis
  has_many :thread_readings, dependent: :destroy

  validates :trigger_source, inclusion: { in: TRIGGER_SOURCES }

  # Clé de concurrence d'AnalyzeEmailJob (#148) : une analyse à la fois par projet
  def self.concurrency_key(analysis_id)
    project_id = where(id: analysis_id).pick(:project_id)
    project_id ? "project-#{project_id}" : "analysis-#{analysis_id}"
  end
  validates :status, inclusion: { in: STATUSES }
end
