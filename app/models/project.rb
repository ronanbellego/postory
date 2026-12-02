class Project < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :invitations, dependent: :destroy
  has_many :project_emails, dependent: :destroy
  has_many :emails, through: :project_emails
  has_many :contacts, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :events, dependent: :destroy

  has_secure_token :inbound_token

  validates :title, presence: true
  validates :inbound_token, uniqueness: true

  # Phases déjà utilisées dans le projet, proposées dans le formulaire d'ajout
  def phase_names
    events.where.not(phase: [nil, ""]).distinct.order(:phase).pluck(:phase)
  end
end
