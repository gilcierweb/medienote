require 'rails_helper'

RSpec.describe 'Residents::MedicationAdministrations', type: :request do
  let(:resident) { create(:resident) }
  let(:prescription) { create(:medication_prescription, resident: resident, name: 'Losartana') }
  let(:nurse) { create(:user, :nurse) }
  let(:caregiver) { create(:user, :caregiver) }
  let(:administration_path) { resident_medication_prescription_administration_path(resident, prescription) }

  let(:valid_params) do
    {
      medication_administration: {
        scheduled_at: '2026-11-05T08:00',
        administered_at: '2026-11-05T08:10',
        status: 'administered',
        reason: ''
      }
    }
  end

  it 'redirects anonymous visitors to sign in' do
    post administration_path, params: valid_params

    expect(response).to redirect_to(new_user_session_path)
    expect(MedicationAdministration.count).to eq(0)
  end

  it 'records an administration for a nurse' do
    sign_in nurse

    expect do
      post administration_path, params: valid_params
    end.to change(MedicationAdministration, :count).by(1)

    administration = MedicationAdministration.last
    expect(administration.medication_prescription).to eq(prescription)
    expect(administration.administered_by).to eq(nurse)
    expect(administration).to be_administered
    expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
  end

  it 'records a refusal with a reason' do
    sign_in nurse
    params = valid_params.deep_merge(medication_administration: { status: 'refused', reason: 'Recusou a medicação' })

    expect do
      post administration_path, params: params
    end.to change(MedicationAdministration, :count).by(1)

    expect(MedicationAdministration.last).to be_refused
    expect(MedicationAdministration.last.reason).to eq('Recusou a medicação')
  end

  it 'rejects a refusal without a reason' do
    sign_in nurse
    params = valid_params.deep_merge(medication_administration: { status: 'refused', reason: '' })

    expect do
      post administration_path, params: params
    end.not_to change(MedicationAdministration, :count)

    expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
    expect(flash[:alert]).to include('Motivo')
  end

  it 'denies a caregiver' do
    sign_in caregiver

    expect do
      post administration_path, params: valid_params
    end.not_to change(MedicationAdministration, :count)

    expect(response).to redirect_to(root_path)
  end
end
