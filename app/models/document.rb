class Document < ApplicationRecord
  # Validation d'une pièce jointe avant son entrée dans la Bibliothèque (#172) : l'import la crée en attente ;
  # les pièces ajoutées autrement, et celles importées avant #172, sont acceptées.
  STATUSES = %w[pending accepted rejected].freeze

  # Étiquettes de la maquette (LibraryHelper::VALUE_ICONS) ; l'utilisateur peut en saisir d'autres
  TAGS = ["contrat et acte", "offre de prêt", "diagnostic", "justificatif", "plans et photos", "copropriété"].freeze

  # Étiquette connue contenue dans un type libre : « diagnostic technique (fictif) » donne « diagnostic »
  def self.known_tag(text)
    value = text.to_s.downcase
    TAGS.find { |tag| value.include?(tag) }
  end

  belongs_to :project
  belongs_to :email, optional: true
  belongs_to :original, class_name: "Document", optional: true, inverse_of: :versions

  has_many :suggestions, dependent: :nullify
  has_many :versions, class_name: "Document", foreign_key: :original_id,
                      inverse_of: :original, dependent: :nullify
  has_many :document_analyses, dependent: :destroy, inverse_of: :document

  has_one_attached :file

  validates :checksum, uniqueness: { scope: :project_id }, allow_nil: true
  validates :status, inclusion: { in: STATUSES }
  validate :original_is_a_piece_of_the_same_project

  # Un document qui porte le nom d'une pièce du projet en devient une nouvelle version
  before_validation :attach_to_existing_piece, on: :create, unless: :original

  # Une pièce est un document d'origine ; ses versions successives pointent vers elle par original_id.
  scope :pieces, -> { where(original_id: nil) }
  scope :accepted, -> { where(status: "accepted") }
  scope :pending, -> { where(status: "pending") }
  # Pièces de la Bibliothèque (#172) : celles dont au moins une version est acceptée
  scope :in_library, -> { pieces.where(id: Document.accepted.select(Arel.sql("COALESCE(original_id, id)"))) }

  # Recherche par nom, sans tenir compte des majuscules. Une pièce est aussi trouvée par le nom
  # de l'une de ses versions. sanitize_sql_like neutralise % et _ tapés par l'utilisateur.
  scope :search, lambda { |query|
    next all if query.blank?

    where(<<~SQL.squish, pattern: "%#{sanitize_sql_like(query.strip)}%")
      documents.name ILIKE :pattern
      OR EXISTS (SELECT 1 FROM documents versions
                 WHERE versions.original_id = documents.id AND versions.name ILIKE :pattern)
    SQL
  }

  # Clé de comparaison des noms : deux documents de même clé sont deux versions d'une même pièce.
  # On ignore l'extension, les majuscules, les accents, et les _ ou - pris pour des espaces :
  # « Compromis de vente.pdf » et « compromis_de_vente.PDF » ont la même clé, pas « Compromis signé.pdf ».
  def self.name_key(name)
    base = name.to_s.strip.delete_suffix(File.extname(name.to_s.strip))
    I18n.transliterate(base).downcase.gsub(/[\s_-]+/, " ").strip.presence
  end

  # Type d'un fichier d'après son extension : « pdf », « png »… ; une note n'a pas de fichier (file_type « note »)
  def self.file_type_for(filename)
    File.extname(filename.to_s).delete_prefix(".").downcase.presence
  end

  def note?
    file_type == "note"
  end

  # Versions de la pièce, la pièce d'origine comprise, de la plus ancienne à la plus récente : la première est la v1.
  # Seules les versions acceptées comptent (#172). Une pièce qui n'en a encore aucune (ouverte depuis la Timeline
  # pour être validée) montre ses versions en attente, ou à défaut toutes.
  def history
    all = [self, *versions].sort_by { |document| [document.received_at || document.created_at, document.id] }
    [all.select(&:accepted?), all.reject(&:rejected?), all].find(&:any?)
  end

  def accepted? = status == "accepted"
  def pending? = status == "pending"
  def rejected? = status == "rejected"

  # Accepter ou refuser la pièce jointe (#172)
  def review!(decision)
    update!(status: decision)
  end

  # Version en vigueur : la plus récente, celle qui fait foi
  def current_version
    history.last
  end

  # Nombre de versions, la pièce d'origine comprise
  def version_count
    history.size
  end

  # Change l'étiquette de la pièce depuis la Bibliothèque, et celle de toutes ses versions, qui la reprennent :
  # en minuscules comme à l'ajout d'une pièce, vide pour la retirer
  def retag(value)
    transaction do
      update!(tag: value.to_s.squish.downcase.presence)
      versions.update_all(tag:, updated_at: Time.current)
    end
    true
  rescue ActiveRecord::RecordInvalid
    false
  end

  # Efface la version et son fichier (#165). Effacer une pièce qui a d'autres versions fait de la plus ancienne
  # restante la nouvelle pièce : les autres versions y sont rattachées, comme le veut original_id.
  def erase!
    transaction do
      successor = versions.min_by { |version| [version.received_at || version.created_at, version.id] }
      if successor
        successor.update_columns(original_id: nil)
        versions.where.not(id: successor.id).update_all(original_id: successor.id)
        versions.reset
      end
      SearchMessage.forget_source("document:#{id}")
      destroy!
    end
  end

  private

  # La pièce reste la première reçue dans l'application, même si la nouvelle version est plus ancienne :
  # history trie les versions par date, la v1 et la version en vigueur restent donc justes.
  # Une nouvelle version sans type ni étiquette reprend ceux de sa pièce.
  def attach_to_existing_piece
    key = self.class.name_key(name)
    return unless key && project

    # Le nom peut être celui de la pièce ou celui de l'une de ses versions. Une note ne devient la version que
    # d'une note, et un fichier jamais celle d'une note : la note « Compromis » ne suit pas « Compromis.pdf ».
    match = project.documents.order(:id).find { |document| same_piece_name?(document, key) }
    return unless match

    piece = match.original || match
    self.original = piece
    self.file_type = piece.file_type if file_type.blank?
    self.tag = piece.tag if tag.blank?
  end

  def same_piece_name?(document, key)
    self.class.name_key(document.name) == key && document.note? == note?
  end

  # Une version pointe vers une pièce (jamais vers une autre version) du même projet
  def original_is_a_piece_of_the_same_project
    return unless original

    errors.add(:original, "doit appartenir au même projet") if original.project_id != project_id
    errors.add(:original, "doit être la première version de la pièce") if original.original_id
    errors.add(:original, "ne peut pas être le document lui-même") if persisted? && original_id == id
  end
end
