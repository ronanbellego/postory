class Project < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :invitations, dependent: :destroy
  has_many :project_emails, dependent: :destroy
  # Mails rattachés : ceux dont le rattachement n'a pas été retiré à la main
  has_many :emails, -> { merge(ProjectEmail.active) }, through: :project_emails
  has_many :project_labels, dependent: :destroy
  has_many :contacts, dependent: :destroy
  has_many :suggestions, dependent: :destroy
  has_many :email_analyses, dependent: :destroy # Analyses faites dans le contexte du projet (#148)
  has_many :thread_readings, dependent: :destroy # Fils lus par l'agent (#148)
  has_many :documents, dependent: :destroy
  has_many :events, dependent: :destroy

  validates :title, presence: true, length: { maximum: 120 }

  # Date du dernier mail rattaché à chacun des projets donnés, par identifiant de projet
  def self.last_mail_dates(projects)
    ProjectEmail.active.where(project: projects).joins(:email).group(:project_id).maximum("emails.sent_at")
  end

  # Remplace les libellés que la boîte donnée associe au projet par ceux choisis (GmailLabelLister::Label) ;
  # les libellés des autres boîtes ne bougent pas. Le nom affiché est rafraîchi au passage. Renvoie les
  # libellés ajoutés, dont il faut importer les mails. Un libellé retiré arrête seulement son import : les
  # mails déjà rattachés restent (#17).
  def choose_labels(mail_account, labels)
    transaction do
      project_labels.where(mail_account:).where.not(gmail_label_id: labels.map(&:id)).destroy_all
      labels.filter_map do |label|
        link = project_labels.find_or_initialize_by(mail_account:, gmail_label_id: label.id)
        added = link.new_record?
        link.update!(name: label.name)
        link if added
      end
    end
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
  # Suggestions de l'agent à examiner, sous un mail encore rattaché au projet : celles de la Timeline (#41)
  def suggestions_to_examine
    suggestions.to_examine.where(email_id: emails.select("emails.id"))
  end

  def phase_names
    events.where.not(phase: [nil, ""]).distinct.order(:phase).pluck(:phase)
  end
end
