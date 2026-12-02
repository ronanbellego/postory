require "digest"

class Invitation < ApplicationRecord
  belongs_to :project
  belongs_to :invited_by, class_name: "User"
  belongs_to :accepted_by, class_name: "User", optional: true

  normalizes :email, with: ->(email) { email.strip.downcase }

  validates :email, presence: true,
                    format: { with: /\A[^@\s]+@[^@\s]+\z/ }
  validates :token_digest, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :pending, lambda {
    where(accepted_at: nil).where("expires_at > ?", Time.current)
  }

  def self.find_by_token(token)
    return if token.blank?

    find_by(token_digest: Digest::SHA256.hexdigest(token))
  end

  def accepted?
    accepted_at.present?
  end

  def expired?
    expires_at <= Time.current
  end

  def pending?
    !accepted? && !expired?
  end

  def accept!(user)
    with_lock do
      verify_acceptance!(user)
      add_membership!(user)
      update!(accepted_at: Time.current, accepted_by: user)
    end
  end

  private

  def verify_acceptance!(user)
    raise ActiveRecord::RecordNotFound unless pending?
    raise ActiveRecord::RecordNotFound unless email.casecmp?(user.email)
    raise ActiveRecord::RecordNotFound unless user.confirmed?
  end

  def add_membership!(user)
    project.memberships.find_or_create_by!(user: user) do |membership|
      membership.role = "member"
    end
  end
end
