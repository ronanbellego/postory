class ProjectEmail < ApplicationRecord
  belongs_to :project, touch: true
  belongs_to :email
  belongs_to :added_by, class_name: "User", optional: true, inverse_of: :added_project_emails

  validates :email_id, uniqueness: { scope: :project_id }
end
