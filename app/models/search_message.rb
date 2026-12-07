class SearchMessage < ApplicationRecord
  ROLES = %w[user assistant].freeze

  belongs_to :search_conversation, inverse_of: :search_messages

  validates :role, inclusion: { in: ROLES }
  validates :content, presence: true
  validates :sources, presence: false
end
