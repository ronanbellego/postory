class MailAccount < ApplicationRecord
  belongs_to :user
  has_many :emails, dependent: :nullify

  encrypts :access_token, :refresh_token

  normalizes :address, with: ->(address) { address.strip.downcase }
end
