require 'rails_helper'

RSpec.describe FamilyBulletinJob do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident) }
  let(:month) { Date.new(2026, 12, 1) }

  def grant_consent(resident)
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
  end

  it 'emails every accessible family member' do
    grant_consent(resident)
    create(:family_member, resident: resident, user: create(:user, :family), authorized_by: manager)

    expect { described_class.perform_now(month) }.to change { ActionMailer::Base.deliveries.count }.by(1)
  end

  it 'skips revoked links and revoked consents' do
    grant_consent(resident)
    revoked_link = create(:family_member, resident: resident, user: create(:user, :family), authorized_by: manager)
    revoked_link.revoke!

    other_resident = create(:resident)
    consent = grant_consent(other_resident)
    create(:family_member, resident: other_resident, user: create(:user, :family), authorized_by: manager)
    consent.update!(revoked_at: Time.current)

    expect { described_class.perform_now(month) }.not_to change { ActionMailer::Base.deliveries.count }
  end
end
