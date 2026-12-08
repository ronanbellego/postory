class SearchConversation < ApplicationRecord
  belongs_to :user
  has_many :search_messages, dependent: :destroy, inverse_of: :search_conversation

  validates :title, presence: true, length: { maximum: 200 }

  scope :latest_first, -> { order(updated_at: :desc, id: :desc) }
end
