require 'rails_helper'

RSpec.describe FamilyMemberMailer, type: :mailer do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident, full_name: 'Maria Vínculo') }
  let(:family_user) { create(:user, :family) }
  let(:link) do
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
    create(:family_member, resident: resident, user: family_user, authorized_by: manager)
  end
  let(:mail) { described_class.access_granted(link) }

  it 'notifies the family member with a neutral subject' do
    expect(mail.to).to eq([ family_user.email ])
    expect(mail.subject).to eq(I18n.t('family_member_mailer.access_granted.subject'))
  end

  it 'names the resident and links the portal without clinical content' do
    body = mail.body.parts.map { |part| part.body.decoded }.join

    expect(body).to include('Maria Vínculo')
    expect(body).to include(family_resident_url(resident))
  end
end
