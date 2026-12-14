# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  confirmation_sent_at   :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :string
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :string
#  locked_at              :datetime
#  otp_consumed_timestep  :bigint
#  otp_recovery_codes     :jsonb            not null
#  otp_required_for_login :boolean          default(FALSE), not null
#  otp_secret             :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  sign_in_count          :integer          default(0), not null
#  unconfirmed_email      :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_unlock_token          (unlock_token) UNIQUE
#
class User < ApplicationRecord
  ROLE_NAMES = %w[admin manager nurse caregiver family].freeze
  STAFF_ROLES = %w[admin manager nurse caregiver].freeze

  rolify

  has_one :profile, dependent: :restrict_with_error
  accepts_nested_attributes_for :profile, update_only: true

  has_many :devices, dependent: :restrict_with_error
  has_many :family_members, dependent: :restrict_with_error
  has_many :family_residents, through: :family_members, source: :resident

  # :registerable is intentionally absent: accounts are created only by an admin.
  devise :database_authenticatable, :recoverable, :rememberable, :validatable,
         :trackable, :lockable, :timeoutable

  encrypts :otp_secret

  def otp_enabled?
    otp_required_for_login? && otp_secret.present?
  end

  def staff?
    roles.exists?(name: STAFF_ROLES)
  end

  def totp
    Totp.new(otp_secret) if otp_secret.present?
  end

  # A code is valid once: the consumed timestep blocks replays inside the
  # same 30 second window.
  def verify_otp(code, at: Time.current)
    timestep = totp&.verify(code, at: at)
    return false if timestep.nil? || timestep == otp_consumed_timestep

    update!(otp_consumed_timestep: timestep)
    true
  end

  def enable_otp!(secret, timestep)
    update!(otp_secret: secret, otp_required_for_login: true, otp_consumed_timestep: timestep)
  end

  def disable_otp!
    update!(otp_secret: nil, otp_required_for_login: false, otp_consumed_timestep: nil, otp_recovery_codes: [])
  end

  RECOVERY_CODE_COUNT = 10

  # Returns the plaintext codes once; only their digests are stored.
  def generate_recovery_codes!
    codes = Array.new(RECOVERY_CODE_COUNT) { SecureRandom.base58(10) }
    update!(otp_recovery_codes: codes.map { |code| self.class.recovery_code_digest(code) })
    codes
  end

  def self.recovery_code_digest(code)
    Digest::SHA256.hexdigest(code.to_s.strip)
  end

  def verify_recovery_code(code)
    digest = self.class.recovery_code_digest(code)
    return false unless otp_recovery_codes.include?(digest)

    update!(otp_recovery_codes: otp_recovery_codes - [ digest ])
    true
  end
end
