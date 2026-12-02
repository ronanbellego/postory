class ProjectEmail < ApplicationRecord
  belongs_to :project
  belongs_to :email
  belongs_to :added_by, class_name: "User", optional: true, inverse_of: :added_project_emails

  validates :email_id, uniqueness: { scope: :project_id }

  # Chaque mail rattaché alimente l'Annuaire du projet
  after_create :extract_contacts

  private

  def extract_contacts
    ContactExtractor.new(project, email).call
  end
end
