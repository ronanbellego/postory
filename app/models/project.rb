class Project < ApplicationRecord
  has_many :memberships, dependent: :destroy
  has_many :users, through: :memberships
  has_many :project_emails, dependent: :destroy
  has_many :emails, through: :project_emails
  has_many :contacts, dependent: :destroy
  has_many :documents, dependent: :destroy
  has_many :events, dependent: :destroy
end
