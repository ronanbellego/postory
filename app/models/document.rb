class Document < ApplicationRecord
  belongs_to :project, touch: true
  belongs_to :email, optional: true
  belongs_to :original, class_name: "Document", optional: true, inverse_of: :versions

  has_many :versions, class_name: "Document", foreign_key: :original_id,
                      inverse_of: :original, dependent: :nullify

  has_one_attached :file

  validates :checksum, uniqueness: { scope: :project_id }, allow_nil: true
end
