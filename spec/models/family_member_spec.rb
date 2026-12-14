require 'rails_helper'

# == Schema Information
#
# Table name: family_members
#
#  id               :bigint           not null, primary key
#  authorized_at    :datetime         not null
#  relationship     :integer          not null
#  revoked_at       :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  authorized_by_id :bigint           not null
#  resident_id      :bigint           not null
#  user_id          :bigint           not null
#
# Indexes
#
#  index_family_members_on_active_resident_and_user  (resident_id,user_id) UNIQUE WHERE (revoked_at IS NULL)
#  index_family_members_on_authorized_by_id          (authorized_by_id)
#  index_family_members_on_resident_id               (resident_id)
#  index_family_members_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (authorized_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
RSpec.describe FamilyMember do
  let(:resident) { create(:resident) }
  let(:family_user) { create(:user, :family) }
  let(:manager) { create(:user, :manager) }
  let(:consent) do
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
  end

  before { consent }

  def build_link(**attributes)
    build(:family_member, resident: resident, user: family_user, authorized_by: manager, **attributes)
  end

  it 'is valid for a family user with a recorded consent' do
    expect(build_link).to be_valid
  end

  it 'requires the user to have the family role' do
    link = build_link(user: create(:user, :caregiver))

    expect(link).not_to be_valid
    expect(link.errors[:user]).to be_present
  end

  it 'requires an active family communication consent' do
    consent.update!(revoked_at: Time.current)

    expect(build_link).not_to be_valid
  end

  it 'allows only one active link per resident and user' do
    create(:family_member, resident: resident, user: family_user, authorized_by: manager)

    link = build_link
    expect(link).not_to be_valid
    expect(link.errors[:user_id]).to be_present
  end

  it 'allows a new link after the previous one is revoked' do
    link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)
    link.revoke!

    expect(build_link).to be_valid
  end

  it 'revokes without deleting the history' do
    link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)

    link.revoke!

    expect(link.reload.revoked_at).to be_present
    expect(described_class.exists?(link.id)).to be(true)
  end

  it 'rejects a revocation before the authorization' do
    link = build_link(authorized_at: 1.day.ago, revoked_at: 2.days.ago)

    expect(link).not_to be_valid
  end

  describe '#accessible?' do
    it 'is true for an active link of a family user with an active consent' do
      expect(create(:family_member, resident: resident, user: family_user, authorized_by: manager)).to be_accessible
    end

    it 'is false after the link is revoked' do
      link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)
      link.revoke!

      expect(link.reload).not_to be_accessible
    end

    it 'is false when the consent is revoked' do
      link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)
      consent.update!(revoked_at: Time.current)

      expect(link.reload).not_to be_accessible
    end

    it 'is false when the family role is removed' do
      link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)
      family_user.remove_role(:family)

      expect(link.reload).not_to be_accessible
    end
  end
end
