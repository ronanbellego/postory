class Email < ApplicationRecord
  belongs_to :user
  belongs_to :mail_account, optional: true

  has_many :project_emails, dependent: :destroy
  has_many :projects, through: :project_emails
  has_many :documents, dependent: :nullify
  has_many :events, dependent: :nullify

  has_one_attached :raw

  normalizes :from_address, with: ->(address) { address.strip.downcase }
  normalizes :to_addresses, :cc_addresses, with: ->(addresses) { addresses.map { |address| address.strip.downcase } }

  validates :message_id, presence: true, uniqueness: true
  validates :from_address, presence: true

  # Toutes les adresses du mail : expéditeur, destinataires et copies, sans doublon
  def addresses
    [from_address, *to_addresses, *cc_addresses].compact_blank.uniq
  end

  # Objet sans les préfixes de réponse et de transfert (« Re : », « TR: », « Fwd: »)
  def topic
    subject.to_s.sub(/\A\s*((re|tr|fwd?)\s*:\s*)+/i, "").strip
  end
end
