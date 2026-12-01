class Event < ApplicationRecord
  KINDS = %w[task milestone event todo waiting].freeze
  STATUSES = %w[open done].freeze

  belongs_to :project, touch: true
  belongs_to :contact, optional: true
  belongs_to :email, optional: true

  validates :kind, inclusion: { in: KINDS }
  validates :status, inclusion: { in: STATUSES }, allow_nil: true
end
