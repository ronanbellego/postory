class Document < ApplicationRecord
  belongs_to :project
  belongs_to :email, optional: true
  belongs_to :original, class_name: "Document", optional: true, inverse_of: :versions

  has_many :versions, class_name: "Document", foreign_key: :original_id,
                      inverse_of: :original, dependent: :nullify

  has_one_attached :file

  validates :checksum, uniqueness: { scope: :project_id }, allow_nil: true

  # Une pièce est un document d'origine ; ses versions successives pointent vers elle par original_id.
  scope :pieces, -> { where(original_id: nil) }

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

  # Version en vigueur : la plus récente des versions de la pièce, ou la pièce elle-même
  def current_version
    [self, *versions].max_by { |document| document.received_at || document.created_at }
  end

  # Nombre de versions, la pièce d'origine comprise
  def version_count
    versions.size + 1
  end
end
