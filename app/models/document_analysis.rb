class DocumentAnalysis < ApplicationRecord
  STATUSES = %w[queued running completed failed].freeze

  belongs_to :document, inverse_of: :document_analyses
  belongs_to :requested_by, class_name: "User", optional: true

  validates :status, inclusion: { in: STATUSES }

  scope :latest_first, -> { order(created_at: :desc, id: :desc) }

  def self.latest_completed
    where(status: "completed").latest_first
  end
end
