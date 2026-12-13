require 'rails_helper'

RSpec.describe 'Residents::MedicationAdministrations', type: :request do
  let(:resident) { create(:resident) }
  let(:prescription) { create(:medication_prescription, resident: resident, name: 'Losartana') }
  let(:nurse) { create(:user, :nurse) }
  let(:caregiver) { create(:user, :caregiver) }
  let(:administrations_path) { resident_medication_prescription_administrations_path(resident, prescription) }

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
    post administrations_path, params: valid_params

    expect(response).to redirect_to(new_user_session_path)
    expect(MedicationAdministration.count).to eq(0)
  end

  it 'records an administration for a nurse' do
    sign_in nurse

    expect do
      post administrations_path, params: valid_params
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
      post administrations_path, params: params
    end.to change(MedicationAdministration, :count).by(1)

    expect(MedicationAdministration.last).to be_refused
    expect(MedicationAdministration.last.reason).to eq('Recusou a medicação')
  end

  it 'rejects a refusal without a reason' do
    sign_in nurse
    params = valid_params.deep_merge(medication_administration: { status: 'refused', reason: '' })

    expect do
      post administrations_path, params: params
    end.not_to change(MedicationAdministration, :count)

    expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
    expect(flash[:alert]).to include('Motivo')
  end

  it 'lets a caregiver record an administration' do
    sign_in caregiver

    expect do
      post administrations_path, params: valid_params
    end.to change(MedicationAdministration, :count).by(1)

    expect(MedicationAdministration.last.administered_by).to eq(caregiver)
  end

  describe 'PATCH /residents/:resident_id/medication_prescriptions/:medication_prescription_id/administrations/:id/check' do
    it 'denies a caregiver administering a high alert prescription' do
      high_alert = create(:medication_prescription, :high_alert, resident: resident)
      sign_in caregiver

      expect do
        post resident_medication_prescription_administrations_path(resident, high_alert), params: valid_params
      end.not_to change(MedicationAdministration, :count)

      expect(response).to redirect_to(root_path)
    end

    it 'denies a caregiver the second check of a high alert administration' do
      high_alert = create(:medication_prescription, :high_alert, resident: resident)
      administration = create(:medication_administration, medication_prescription: high_alert,
                                                          administered_by: create(:user, :nurse))
      sign_in caregiver

      patch check_resident_medication_prescription_administration_path(resident, high_alert, administration)

      expect(response).to redirect_to(root_path)
      expect(administration.reload.second_check_by).to be_nil
    end

    it 'records a second check by another professional' do
      sign_in nurse
      administration = create(:medication_administration, medication_prescription: prescription,
                                                          administered_by: create(:user, :nurse))

      patch check_resident_medication_prescription_administration_path(resident, prescription, administration)

      expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
      administration.reload
      expect(administration.second_check_by).to eq(nurse)
      expect(administration.second_checked_at).to be_present
    end

    it 'rejects a second check by the administrator' do
      sign_in nurse
      administration = create(:medication_administration, medication_prescription: prescription,
                                                          administered_by: nurse)

      patch check_resident_medication_prescription_administration_path(resident, prescription, administration)

      expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
      expect(flash[:alert]).to include('diferente')
      expect(administration.reload.second_check_by).to be_nil
    end
  end
end
