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
  # Boîtes à synchroniser : actives, et dont le compte n'est pas en cours de suppression (#165)
  scope :syncable, -> { active.joins(:user).where(users: { erasing_at: nil }) }

  validates :provider, inclusion: { in: PROVIDERS }
  validates :status, inclusion: { in: STATUSES }
  validates :address, presence: true, uniqueness: { scope: %i[user_id provider] }

  # Même règle que le scope syncable, pour un job déjà en file quand la suppression du compte a été demandée
  def syncable?
    status == "active" && user.erasing_at.nil?
  end
end
