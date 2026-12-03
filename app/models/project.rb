class Project < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :invitations, dependent: :destroy
  has_many :project_emails, dependent: :destroy
  has_many :emails, through: :project_emails
  has_many :contacts, dependent: :destroy
  has_many :suggestions, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :events, dependent: :destroy

  has_secure_token :inbound_token

  validates :title, presence: true, length: { maximum: 120 }
  validates :inbound_token, uniqueness: true

  # Date du dernier mail rattaché à chacun des projets donnés, par identifiant de projet
  def self.last_mail_dates(projects)
    ProjectEmail.where(project: projects).joins(:email).group(:project_id).maximum("emails.sent_at")
  end

  # Partagé dès qu'un autre membre que le propriétaire y a accès
  def shared?
    memberships.size > 1
  end

  def archived?
    status == "archived"
  end

  # Rôles et organisations déjà donnés aux contacts du projet, proposés quand on modifie un contact
  def contact_roles
    contacts.where.not(role: [nil, ""]).distinct.order(:role).pluck(:role)
  end

  def contact_organizations
    contacts.where.not(organization: [nil, ""]).distinct.order(:organization).pluck(:organization)
  end

  # Phases déjà utilisées dans le projet, proposées dans le formulaire d'ajout
  def phase_names
    events.where.not(phase: [nil, ""]).distinct.order(:phase).pluck(:phase)
  end
end
