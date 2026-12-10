class Contact < ApplicationRecord
  # Messageries grand public : leur domaine ne dit rien de l'organisation
  PERSONAL_DOMAINS = %w[
    gmail.com googlemail.com outlook.com outlook.fr hotmail.com hotmail.fr live.com live.fr msn.com
    yahoo.com yahoo.fr icloud.com me.com orange.fr wanadoo.fr free.fr sfr.fr neuf.fr laposte.net
    bbox.fr aol.com proton.me protonmail.com gmx.fr gmx.com
  ].freeze
  # Suffixes de deuxième niveau : « banque.co.uk » donne « Banque »
  SECOND_LEVEL_SUFFIXES = %w[co com gouv asso org net].freeze
  # Mots du domaine qui reprennent leurs accents, et petits mots laissés en minuscules
  DOMAIN_WORDS = {
    "etude" => "Étude", "associes" => "Associés", "societe" => "Société", "credit" => "Crédit",
    "generale" => "Générale", "immobiliere" => "Immobilière", "immobilier" => "Immobilier"
  }.freeze
  SMALL_WORDS = %w[et de des du la le les en].freeze
  # Domaines réservés aux exemples et aux tests (RFC 2606) : aucun site derrière
  RESERVED_TOP_LEVELS = %w[example test invalid localhost].freeze

  # Validation d'un contact tiré des en-têtes avant son entrée dans l'Annuaire (#172) : ContactExtractor le crée
  # en attente ; un contact refusé garde sa ligne, pour ne pas revenir au mail suivant.
  STATUSES = %w[pending accepted rejected].freeze

  # Nom affiché d'un contact qui n'a ni nom ni adresse
  UNNAMED = "Contact sans nom".freeze

  # Une pièce envoyée par le contact (voir sent_pieces)
  SentPiece = Data.define(:piece_id, :document, :version_count)

  belongs_to :project
  has_many :events, dependent: :nullify

  normalizes :address, with: ->(address) { address.strip.downcase }

  validates :address, uniqueness: { scope: :project_id }, allow_nil: true
  validates :status, inclusion: { in: STATUSES }
  validates :role, length: { maximum: 60 }
  validates :organization, length: { maximum: 100 }

  scope :accepted, -> { where(status: "accepted") }
  scope :pending, -> { where(status: "pending") }

  # Organisation déduite du domaine de l'adresse : « etude-martin.fr » donne « Étude Martin ».
  # Rien pour une messagerie grand public.
  def self.organization_for(address)
    domain = address.to_s.split("@", 2).last.to_s.downcase
    return if domain.blank? || PERSONAL_DOMAINS.include?(domain)

    labels = domain.split(".")
    labels.pop if labels.size > 1
    labels.pop if labels.size > 1 && SECOND_LEVEL_SUFFIXES.include?(labels.last)
    words = labels.last.to_s.split(/[-_]+/).compact_blank
    words.each_with_index.map { |word, index| domain_word(word, first: index.zero?) }.join(" ").presence
  end

  def self.domain_word(word, first:)
    return word if !first && SMALL_WORDS.include?(word)

    DOMAIN_WORDS.fetch(word) { word.capitalize }
  end
  private_class_method :domain_word

  # Domaine dont le site web est probablement celui de l'organisation : ni messagerie grand public,
  # ni domaine réservé. Le sous-domaine de messagerie est retiré (« mail.banque.fr » donne « banque.fr »).
  def self.website_domain_for(address)
    domain = address.to_s.split("@", 2).last.to_s.downcase
    labels = domain.split(".")
    return if labels.size < 2 || PERSONAL_DOMAINS.include?(domain) || RESERVED_TOP_LEVELS.include?(labels.last)

    keep = SECOND_LEVEL_SUFFIXES.include?(labels[-2]) && labels.size > 2 ? 3 : 2
    labels.last(keep).join(".")
  end

  # Mails rattachés au projet où figure l'adresse du contact, du plus récent au plus ancien
  def emails
    return Email.none if address.blank?

    project.emails.involving(address).order(Arel.sql("emails.sent_at DESC NULLS LAST"))
  end

  # Pièces envoyées par le contact, une par pièce comme dans les cartes d'organisation : la version
  # la plus récente qu'il a envoyée, et le nombre de versions venues de lui
  def sent_pieces
    versions_by_piece = sent_documents.to_a.group_by { |document| document.original_id || document.id }
    versions_by_piece.map do |piece_id, versions|
      SentPiece.new(piece_id:, document: versions.first, version_count: versions.size)
    end
  end

  # Versions de pièces arrivées par un mail rattaché au projet que le contact a envoyé, de la plus récente
  # à la plus ancienne
  def sent_documents
    return Document.none if address.blank?

    project.documents.accepted.joins(:email).where(emails: { from_address: address })
           .where(email_id: project.emails.select(:id)).includes(:email)
           .order(Arel.sql("documents.received_at DESC NULLS LAST"))
  end

  # Contacts d'un projet, parmi les adresses données, que plus aucun mail du projet ne mentionne et qu'aucune
  # tâche ni aucun événement ne cite : ils partent avec les mails effacés (#165).
  #   project.contacts.without_mail(email.addresses)
  def self.without_mail(addresses)
    mail = Email.joins(:project_emails).merge(ProjectEmail.active)
                .where("project_emails.project_id = contacts.project_id")
                .where("emails.from_address = contacts.address " \
                       "OR emails.to_addresses @> ARRAY[contacts.address]::varchar[] " \
                       "OR emails.cc_addresses @> ARRAY[contacts.address]::varchar[]")
    where(address: addresses).where.missing(:events).where.not(mail.arel.exists)
  end

  # Nom affiché : le nom s'il est connu, sinon l'adresse ; rien n'impose l'un ou l'autre en base
  def display_name
    name.presence || address.presence || UNNAMED
  end

  def new?
    reviewed_at.nil?
  end

  def pending? = status == "pending"

  # Accepté ou refusé par l'utilisateur (#172) : la décision remplit reviewed_at
  def review!(decision)
    update!(status: decision, reviewed_at: Time.current)
  end
end
