# == Schema Information
#
# Table name: offline_sync_receipts
#
#  id                           :bigint           not null, primary key
#  lock_version                 :integer          default(0), not null
#  payload_digest               :string           not null
#  status                       :integer          default("applied"), not null
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  client_mutation_id           :uuid             not null
#  daily_record_id              :bigint
#  medication_administration_id :bigint
#  user_id                      :bigint           not null
#
# Indexes
#
#  index_offline_sync_receipts_on_daily_record_id                 (daily_record_id)
#  index_offline_sync_receipts_on_medication_administration_id    (medication_administration_id)
#  index_offline_sync_receipts_on_user_id_and_client_mutation_id  (user_id,client_mutation_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (daily_record_id => daily_records.id) ON DELETE => restrict
#  fk_rails_...  (medication_administration_id => medication_administrations.id) ON DELETE => restrict
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :offline_sync_receipt do
    user
    daily_record
    client_mutation_id { SecureRandom.uuid }
    payload_digest { Digest::SHA256.hexdigest('payload') }
    status { :applied }
    lock_version { 0 }
  end
end
