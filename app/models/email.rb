class Email < ApplicationRecord
  belongs_to :user
  belongs_to :mail_account, optional: true

  # Identifiants et libellés Gmail, propres à chaque boîte qui a reçu le mail
  has_many :mailbox_messages, dependent: :destroy
  has_many :project_emails, dependent: :destroy
  has_many :projects, through: :project_emails
  has_many :documents, dependent: :nullify
  has_many :events, dependent: :nullify
  has_many :suggestions, dependent: :destroy
  has_many :email_analyses, dependent: :destroy, inverse_of: :email
  has_many :thread_readings, dependent: :destroy

  has_one_attached :raw

  normalizes :from_address, with: ->(address) { address.strip.downcase }
  normalizes :to_addresses, :cc_addresses, with: ->(addresses) { addresses.map { |address| address.strip.downcase } }

  validates :message_id, presence: true, uniqueness: true
  validates :from_address, presence: true

  # Mails où figure l'adresse : en expéditeur, en destinataire ou en copie
  scope :involving, lambda { |address|
    where("emails.from_address = :address OR emails.to_addresses @> ARRAY[:address]::varchar[] " \
          "OR emails.cc_addresses @> ARRAY[:address]::varchar[]", address: address)
  }

  # Clé du fil de conversation de chaque mail, par identifiant : le message_id du premier mail du fil.
  # On remonte les in_reply_to parmi les mails donnés ; si le mail d'origine n'en fait pas partie,
  # son message_id sert de clé, pour que deux réponses au même mail restent dans le même fil.
  def self.thread_keys(emails)
    by_message_id = emails.index_by(&:message_id)
    emails.to_h { |email| [email.id, thread_key(email, by_message_id)] }
  end

  def self.thread_key(email, by_message_id)
    current = email
    seen = Set.new
    while current.in_reply_to.present? && seen.add?(current.in_reply_to)
      parent = by_message_id[current.in_reply_to]
      break unless parent

      current = parent
    end
    current.in_reply_to.presence || current.message_id
  end
  private_class_method :thread_key

  # Place de l'adresse dans le mail : "from", "to" ou "cc" ; rien si elle n'y figure pas
  def position_of(address)
    if from_address == address then "from"
    elsif to_addresses.include?(address) then "to"
    elsif cc_addresses.include?(address) then "cc"
    end
  end

  # Toutes les adresses du mail : expéditeur, destinataires et copies, sans doublon
  def addresses
    [from_address, *to_addresses, *cc_addresses].compact_blank.uniq
  end
end
