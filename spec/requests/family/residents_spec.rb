require 'rails_helper'

RSpec.describe 'Family::Residents', type: :request do
  let(:resident) { create(:resident) }
  let(:other_resident) { create(:resident, full_name: 'Outro Residente') }
  let(:family_user) { create(:user, :family) }
  let(:other_family_user) { create(:user, :family) }
  let(:manager) { create(:user, :manager) }
  let(:consent) do
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
  end
  let(:link) { create(:family_member, resident: resident, user: family_user, authorized_by: manager) }

  before do
    consent
    link
    other_resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                                    granted_by: manager, granted_at: Time.current)
    create(:family_member, resident: other_resident, user: other_family_user, authorized_by: manager)
  end

  it 'lists only the residents linked to the signed in family member' do
    sign_in family_user

    get family_residents_path

    expect(response.body).to include(resident.full_name)
    expect(response.body).not_to include(other_resident.full_name)
  end

  it 'shows the structured summary, logs the access and never the clinical text' do
    record = create(:daily_record, :completed, resident: resident,
                                               general_notes: 'TEXTO-CLINICO-SENSIVEL',
                                               incident_notes: 'INCIDENTE-TEXTO-SENSIVEL',
                                               appetite_status: :good)
    create(:daily_record_incident, daily_record: record, description: 'DESCRICAO-SENSIVEL')
    prescription = create(:medication_prescription, resident: resident, name: 'Medicamento-Sensivel')
    create(:medication_administration, medication_prescription: prescription, scheduled_at: Time.current)
    sign_in family_user

    expect { get family_resident_path(resident) }.to change(AccessLog, :count).by(1)

    body = response.body
    expect(body).to include(resident.full_name)
    expect(body).not_to include('TEXTO-CLINICO-SENSIVEL', 'INCIDENTE-TEXTO-SENSIVEL',
                               'DESCRICAO-SENSIVEL', 'Medicamento-Sensivel')
    expect(AccessLog.last).to have_attributes(user: family_user, resource: resident, action: 'view')
  end

  it 'does not find a resident without a link' do
    sign_in create(:user, :family)

    get family_resident_path(resident)

    expect(response).to have_http_status(:not_found)
  end

  it 'does not find a resident after the link is revoked' do
    link.revoke!
    sign_in family_user

    get family_resident_path(resident)

    expect(response).to have_http_status(:not_found)
  end

  it 'does not find a resident when the consent is revoked' do
    consent.update!(revoked_at: Time.current)
    sign_in family_user

    get family_resident_path(resident)

    expect(response).to have_http_status(:not_found)
  end

  it 'redirects staff without the family role' do
    sign_in manager

    get family_residents_path

    expect(response).to redirect_to(root_path)
  end
end
