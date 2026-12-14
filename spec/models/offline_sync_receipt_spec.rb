require 'rails_helper'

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
RSpec.describe OfflineSyncReceipt, type: :model do
  subject(:receipt) { build(:offline_sync_receipt) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:daily_record).optional }
  it { is_expected.to belong_to(:medication_administration).optional }
  it { is_expected.to validate_presence_of(:client_mutation_id) }
  it { is_expected.to validate_presence_of(:payload_digest) }

  it 'accepts a receipt for a medication administration' do
    administration = create(:medication_administration)
    receipt.daily_record = nil
    receipt.medication_administration = administration

    expect(receipt).to be_valid
    receipt.save!
    expect(receipt.reload.medication_administration).to eq(administration)
  end

  it 'rejects a receipt without a target' do
    receipt.daily_record = nil
    receipt.medication_administration = nil

    expect(receipt).not_to be_valid
    expect(receipt.errors[:base]).to be_present
  end

  it 'rejects a receipt with two targets' do
    receipt.medication_administration = create(:medication_administration)

    expect(receipt).not_to be_valid
    expect(receipt.errors[:base]).to be_present
  end

  it 'validates one receipt per user and mutation' do
    existing = create(:offline_sync_receipt)
    receipt.client_mutation_id = existing.client_mutation_id
    receipt.user = existing.user

    expect(receipt).not_to be_valid
    expect(receipt.errors[:client_mutation_id]).to be_present
  end

  it 'defines the status enum' do
    expect(described_class.statuses).to eq('applied' => 0, 'duplicate' => 1)
  end
end
