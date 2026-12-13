FactoryBot.define do
  factory :device do
    user
    device_id { SecureRandom.uuid }
    secret { 'device-secret' }
    expires_at { 30.days.from_now }
  end
end
