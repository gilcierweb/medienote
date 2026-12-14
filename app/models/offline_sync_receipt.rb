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
class OfflineSyncReceipt < ApplicationRecord
  belongs_to :user
  belongs_to :daily_record, optional: true
  belongs_to :medication_administration, optional: true

  enum :status, { applied: 0, duplicate: 1 }, validate: true

  validates :client_mutation_id, presence: true, uniqueness: { scope: :user_id }
  validates :payload_digest, presence: true
  validate :exactly_one_target

  private

  # Mirrors the database check: a receipt points to a record or an
  # administration, never both and never none.
  def exactly_one_target
    return if [ daily_record, medication_administration ].compact.one?

    errors.add(:base, :exactly_one_target)
  end
end
