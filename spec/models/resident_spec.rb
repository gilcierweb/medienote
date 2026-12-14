require 'rails_helper'

# == Schema Information
#
# Table name: residents
#
#  id           :bigint           not null, primary key
#  admission_on :date
#  birth_date   :date
#  full_name    :string           not null
#  public_uuid  :uuid             not null
#  room_number  :string
#  status       :integer          default("active"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_residents_on_public_uuid                  (public_uuid) UNIQUE
#  index_residents_on_status_and_full_name_and_id  (status,full_name,id)
#
RSpec.describe Resident, type: :model do
  subject(:resident) { build(:resident) }

  it { is_expected.to be_valid }
  it { is_expected.to validate_presence_of(:full_name) }

  it do
    expect(resident).to define_enum_for(:status)
      .with_values(active: 0, inactive: 1, archived: 2)
      .backed_by_column_of_type(:integer)
  end

  it 'stores status as smallint' do
    column = ActiveRecord::Base.connection.columns(:residents).find { |item| item.name == 'status' }

    expect(column.sql_type).to eq('smallint')
  end

  it 'rejects a birth date in the future' do
    resident.birth_date = Date.current + 1.day

    expect(resident).not_to be_valid
    expect(resident.errors[:birth_date]).to be_present
  end

  it 'accepts an unknown birth date' do
    resident.birth_date = nil

    expect(resident).to be_valid
  end

  it 'generates a public_uuid before validation' do
    resident = build(:resident, public_uuid: nil)

    resident.valid?

    expect(resident.public_uuid).to be_present
  end

  it 'keeps public_uuid immutable' do
    resident = create(:resident)
    original_uuid = resident.public_uuid

    expect { resident.update!(public_uuid: SecureRandom.uuid) }
      .to raise_error(ActiveRecord::ReadonlyAttributeError)
    expect(resident.reload.public_uuid).to eq(original_uuid)
  end

  it 'uses public_uuid as the route parameter' do
    resident = create(:resident)

    expect(resident.to_param).to eq(resident.public_uuid)
  end

  describe 'photo' do
    def attach(file_name, content_type)
      resident.photo.attach(
        io: file_fixture(file_name).open,
        filename: file_name,
        content_type: content_type
      )
    end

    def grant_photo_consent(purpose: :photo, revoked_at: nil)
      resident.consents.build(
        purpose: purpose,
        legal_basis: :consent,
        granted_by: User.new,
        granted_at: Time.current,
        revoked_at: revoked_at
      )
    end

    it 'accepts a PNG with recorded photo consent' do
      grant_photo_consent
      attach('photo.png', 'image/png')

      expect(resident).to be_valid
    end

    it 'accepts a JPEG with recorded photo consent' do
      grant_photo_consent
      attach('photo.jpg', 'image/jpeg')

      expect(resident).to be_valid
    end

    it 'requires recorded photo consent' do
      attach('photo.png', 'image/png')

      expect(resident).not_to be_valid
      expect(resident.errors.of_kind?(:photo, :consent_required)).to be(true)
    end

    it 'rejects a photo whose consent was revoked' do
      grant_photo_consent(revoked_at: Time.current)
      attach('photo.png', 'image/png')

      expect(resident).not_to be_valid
      expect(resident.errors.of_kind?(:photo, :consent_required)).to be(true)
    end

    it 'ignores consent recorded for another purpose' do
      grant_photo_consent(purpose: :research)
      attach('photo.png', 'image/png')

      expect(resident).not_to be_valid
      expect(resident.errors.of_kind?(:photo, :consent_required)).to be(true)
    end

    it 'rejects a file whose content is not JPEG or PNG, even with an allowed extension' do
      grant_photo_consent
      attach('document.svg', 'image/png')

      expect(resident).not_to be_valid
      expect(resident.errors[:photo]).to be_present
    end

    it 'rejects a file larger than 5 MB' do
      grant_photo_consent
      resident.photo.attach(
        io: StringIO.new("\x89PNG\r\n\x1a\n".b + ("\0" * 6.megabytes)),
        filename: 'big.png',
        content_type: 'image/png'
      )

      expect(resident).not_to be_valid
      expect(resident.errors[:photo]).to be_present
    end
  end

  describe 'family access' do
    let(:resident) { create(:resident) }
    let(:manager) { create(:user, :manager) }
    let(:link) { create(:family_member, resident: resident, authorized_by: manager) }

    before do
      resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                                granted_by: manager, granted_at: Time.current)
      link
    end

    it 'revokes active links when the resident becomes inactive' do
      resident.update!(status: :inactive)

      expect(link.reload.revoked_at).to be_present
    end

    it 'revokes active links when the resident is archived' do
      resident.update!(status: :archived)

      expect(link.reload.revoked_at).to be_present
    end

    it 'keeps links while the resident stays active' do
      resident.update!(room_number: '202')

      expect(link.reload.revoked_at).to be_nil
    end
  end
end
