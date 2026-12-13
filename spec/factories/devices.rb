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
FactoryBot.define do
  factory :device do
    user
    device_id { SecureRandom.uuid }
    secret { 'device-secret' }
    expires_at { 30.days.from_now }
  end
end
