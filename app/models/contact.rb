class Contact < ApplicationRecord
  belongs_to :project, touch: true
  has_many :events, dependent: :nullify

  normalizes :address, with: ->(address) { address.strip.downcase }

  validates :address, uniqueness: { scope: :project_id }, allow_nil: true
end
