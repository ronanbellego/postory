class MailAccount < ApplicationRecord
  PROVIDERS = %w[gmail outlook].freeze
  STATUSES = %w[active revoked error].freeze

  belongs_to :user
  has_many :emails, dependent: :nullify
  has_many :mailbox_messages, dependent: :destroy
  has_many :project_labels, dependent: :destroy

  encrypts :access_token, :refresh_token

  normalizes :address, with: ->(address) { address.strip.downcase }

  scope :gmail, -> { where(provider: "gmail") }
  scope :active, -> { where(status: "active") }

  validates :provider, inclusion: { in: PROVIDERS }
  validates :status, inclusion: { in: STATUSES }
  validates :address, presence: true, uniqueness: { scope: %i[user_id provider] }
end
