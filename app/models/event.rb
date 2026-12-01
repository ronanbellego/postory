class Event < ApplicationRecord
  KINDS = %w[event task].freeze
  STATUSES = %w[open done].freeze

  belongs_to :project
  belongs_to :contact, optional: true
  belongs_to :email, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true
end
