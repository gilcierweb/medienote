require 'rails_helper'

RSpec.describe FamilyBulletinMailer, type: :mailer do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident, full_name: 'Maria Boletim') }
  let(:family_user) { create(:user, :family) }
  let(:month) { Date.new(2026, 12, 1) }
  let(:link) do
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
    create(:family_member, resident: resident, user: family_user, authorized_by: manager)
  end
  let(:mail) { described_class.monthly(family_member: link, month: month) }

  it 'sends to the family member with a neutral subject' do
    expect(mail.to).to eq([ family_user.email ])
    expect(mail.subject).to eq(I18n.t('family_bulletin_mailer.monthly.subject'))
  end

  it 'summarizes the month with structured counts and the portal link' do
    create(:daily_record, :completed, resident: resident, recorded_on: month)
    create(:daily_record, :completed, resident: resident, shift: create(:shift), recorded_on: month)
    prescription = create(:medication_prescription, resident: resident)
    create(:medication_administration, medication_prescription: prescription,
                                       scheduled_at: month.beginning_of_day + 8.hours)

    body = mail.body.parts.map { |part| part.body.decoded }.join

    expect(body).to include('Maria Boletim')
    expect(body).to include('12/2026')
    expect(body).to include('2 rondas concluídas')
    expect(body).to include('Medicações administradas: 1')
    expect(body).to include(family_resident_url(resident))
  end
end
