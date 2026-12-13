require 'rails_helper'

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
RSpec.describe Device, type: :model do
  subject(:device) { build(:device) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:device_id) }

  it 'validates uniqueness of device_id' do
    create(:device, device_id: device.device_id)

    expect(device).not_to be_valid
    expect(device.errors[:device_id]).to be_present
  end
  it { is_expected.to validate_presence_of(:expires_at) }

  it 'validates presence of secret_digest without a secret' do
    device.secret = nil
    device.secret_digest = nil

    expect(device).not_to be_valid
    expect(device.errors[:secret_digest]).to be_present
  end

  describe 'secret' do
    it 'requires a secret on create' do
      device.secret = nil

      expect(device).not_to be_valid
      expect(device.errors[:secret]).to be_present
    end

    it 'stores only the digest of the secret' do
      device.secret = 'device-secret'
      device.valid?

      expect(device.secret_digest).to eq(described_class.digest('device-secret'))
      expect(device.secret_digest).not_to eq('device-secret')
    end
  end

  describe '.digest' do
    it 'returns a deterministic SHA-256 hex digest' do
      expect(described_class.digest('secret')).to eq(described_class.digest('secret'))
      expect(described_class.digest('secret')).to match(/\A\h{64}\z/)
      expect(described_class.digest('secret')).not_to eq(described_class.digest('other'))
    end
  end

  describe '#active?' do
    it 'is true when not revoked and not expired' do
      expect(device).to be_active
    end

    it 'is false when revoked' do
      device.revoked_at = Time.current

      expect(device).not_to be_active
    end

    it 'is false when expired' do
      device.expires_at = 1.minute.ago

      expect(device).not_to be_active
    end
  end

  describe '#authorized?' do
    before { device.secret_digest = described_class.digest('device-secret') }

    it 'accepts the matching secret' do
      expect(device.authorized?('device-secret')).to be(true)
    end

    it 'rejects another secret' do
      expect(device.authorized?('other-secret')).to be(false)
    end

    it 'rejects the matching secret when inactive' do
      device.revoked_at = Time.current

      expect(device.authorized?('device-secret')).to be(false)
    end
  end

  describe '#revoke!' do
    it 'marks the device as revoked' do
      device.save!

      expect { device.revoke! }.to change(device, :revoked_at).from(nil)
      expect(device).to be_revoked
    end
  end
end
