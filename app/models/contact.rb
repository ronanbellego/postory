class Contact < ApplicationRecord
  belongs_to :project
  has_many :events, dependent: :nullify

  normalizes :address, with: ->(address) { address.strip.downcase }
end
