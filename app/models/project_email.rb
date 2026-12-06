class ProjectEmail < ApplicationRecord
  # Origine du rattachement : un libellé Gmail associé au projet, ou un fichier .eml importé à la main.
  # La synchronisation Gmail ne retire jamais un mail importé en fichier.
  SOURCES = %w[label file].freeze

  belongs_to :project
  belongs_to :email
  belongs_to :added_by, class_name: "User", optional: true, inverse_of: :added_project_emails

  validates :email_id, uniqueness: { scope: :project_id }
  validates :source, inclusion: { in: SOURCES }

  # Rattachements en vigueur : pas retirés à la main par « Retirer de ce projet »
  scope :active, -> { where(removed_at: nil) }

  # Rattacher un mail ne lance pas d'analyse : l'agent lit les fils de conversation du projet (ProjectReading, #148),
  # pour que l'import de tout un libellé ne déclenche pas une analyse par mail
  after_create :extract_contacts

  private

  def extract_contacts
    ContactExtractor.new(project, email).call
  end
end
