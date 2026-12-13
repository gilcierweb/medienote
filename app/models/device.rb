# == Schema Information
#
# Table name: devices
#
#  id            :bigint           not null, primary key
#  expires_at    :datetime         not null
#  last_used_at  :datetime
#  revoked_at    :datetime
#  secret_digest :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  device_id     :uuid             not null
#  user_id       :bigint           not null
#
# Indexes
#
#  index_devices_on_device_id               (device_id) UNIQUE
#  index_devices_on_user_id_and_revoked_at  (user_id,revoked_at)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
class Device < ApplicationRecord
  EXPIRES_IN = 30.days

  belongs_to :user

  attr_accessor :secret

  before_validation :digest_secret, on: :create

  validates :device_id, presence: true, uniqueness: true
  validates :secret, presence: true, on: :create
  validates :secret_digest, presence: true
  validates :expires_at, presence: true

  scope :active, -> { where(revoked_at: nil).where(expires_at: Time.current..) }

  def self.digest(secret)
    Digest::SHA256.hexdigest(secret.to_s)
  end

  def active?
    revoked_at.nil? && expires_at.future?
  end

  def revoked?
    revoked_at.present?
  end

  def authorized?(secret)
    return false unless active?

    ActiveSupport::SecurityUtils.secure_compare(secret_digest, self.class.digest(secret))
  end

  def revoke!
    update!(revoked_at: Time.current)
  end

  def to_param
    device_id
  end

  private

  def digest_secret
    self.secret_digest = self.class.digest(secret) if secret.present?
  end
end
