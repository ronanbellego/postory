class EmailAnalysis < ApplicationRecord
  TRIGGER_SOURCES = %w[automatic manual].freeze
  STATUSES = %w[queued running completed failed].freeze

  belongs_to :email, inverse_of: :email_analyses

  belongs_to :requested_by,
             class_name: "User",
             optional: true,
             inverse_of: :requested_email_analyses

  has_many :suggestions,
           dependent: :destroy,
           inverse_of: :email_analysis

  validates :trigger_source, inclusion: { in: TRIGGER_SOURCES }
  validates :status, inclusion: { in: STATUSES }
end
