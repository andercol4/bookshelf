class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :email_address, presence: true, uniqueness: true,
                            format: { with: URI::MailTo::EMAIL_REGEXP }

  def revoked? = revoked_at.present?

  def revoke!
    transaction do
      update!(revoked_at: Time.current)
      sessions.destroy_all
    end
  end

  def restore! = update!(revoked_at: nil)
end
