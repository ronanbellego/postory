class User < ApplicationRecord
  PASSWORD_COMPLEXITY = /\A(?=.*\p{Lu})(?=.*\p{N})(?=.*[\p{P}\p{S}]).+\z/

  devise :database_authenticatable, :registerable,
         :recoverable, :validatable,
         :confirmable, :lockable, :timeoutable

  validates :password,
            format: {
              with: PASSWORD_COMPLEXITY,
              message: "doit contenir au moins une majuscule, un chiffre et un caractère spécial"
            },
            if: -> { password.present? }

  has_many :sent_invitations, class_name: "Invitation", foreign_key: :invited_by_id, inverse_of: :invited_by,
                              dependent: :destroy
  has_many :accepted_invitations, class_name: "Invitation", foreign_key: :accepted_by_id, inverse_of: :accepted_by,
                                  dependent: :nullify
  has_many :memberships, dependent: :destroy
  has_many :projects, through: :memberships
  has_many :mail_accounts, dependent: :destroy
  has_many :emails, dependent: :destroy
  has_many :added_project_emails, class_name: "ProjectEmail", foreign_key: :added_by_id,
                                  inverse_of: :added_by, dependent: :nullify
  has_many :requested_email_analyses,
           class_name: "EmailAnalysis",
           foreign_key: :requested_by_id,
           inverse_of: :requested_by,
           dependent: :nullify
  has_many :search_conversations, dependent: :destroy
  has_many :erased_messages, dependent: :delete_all
  has_many :requested_document_analyses, class_name: "DocumentAnalysis", foreign_key: :requested_by_id,
                                         inverse_of: :requested_by, dependent: :nullify

  # Comptes dont la suppression a été demandée (#165) : effacés en arrière-plan par AccountEraser
  scope :erasing, -> { where.not(erasing_at: nil) }

  # Un compte en cours de suppression n'accepte plus aucune connexion, jusqu'à sa disparition : Devise le vérifie
  # à chaque requête, ce qui coupe aussi les sessions ouvertes ailleurs, et ni le déverrouillage au bout de
  # 15 minutes ni un nouveau mot de passe ne le rouvrent (revue de #208)
  def active_for_authentication?
    super && erasing_at.nil?
  end

  def inactive_message
    erasing_at ? :account_erasing : super
  end
end
