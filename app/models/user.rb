class User < ApplicationRecord
  # Others available are: :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :confirmable, :lockable

  has_many :memberships, dependent: :destroy
  has_many :projects, through: :memberships
  has_many :mail_accounts, dependent: :destroy
  has_many :emails, dependent: :destroy
  has_many :added_project_emails, class_name: "ProjectEmail", foreign_key: :added_by_id,
                                  inverse_of: :added_by, dependent: :nullify
end
