require 'rails_helper'

RSpec.describe 'Residents::MedicationPrescriptions', type: :request do
  let(:resident) { create(:resident, full_name: 'Maria Medicada') }
  let(:nurse) { create(:user, :nurse) }
  let(:manager) { create(:user, :manager) }
  let(:caregiver) { create(:user, :caregiver) }

  let(:valid_params) do
    {
      medication_prescription: {
        name: 'Losartana',
        dose: '50 mg',
        route: 'oral',
        frequency: 'scheduled',
        high_alert: '1',
        source_document: 'Prescrição médica de 13/12/2026 - CRM 12345',
        starts_on: Date.current.to_s,
        schedules_attributes: { '0' => { time_of_day: '08:00' },
                                '1' => { time_of_day: '20:00' } }
      }
    }
  end

  describe 'access control' do
    it 'redirects anonymous visitors to sign in' do
      get resident_medication_prescriptions_path(resident)

      expect(response).to redirect_to(new_user_session_path)
    end

    it 'lets a nurse read the medication list' do
      sign_in nurse

      get resident_medication_prescriptions_path(resident)

      expect(response).to have_http_status(:ok)
    end

    it 'lets a caregiver read the medication list' do
      sign_in caregiver

      get resident_medication_prescriptions_path(resident)

      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /residents/:resident_id/medication_prescriptions' do
    it 'links the resident page to the medication list for a nurse' do
      sign_in nurse

      get resident_path(resident)

      expect(response.body).to include(resident_medication_prescriptions_path(resident))
    end

    it 'lists only the prescriptions and allergies of the resident' do
      sign_in nurse
      other = create(:resident)
      create(:medication_prescription, resident: resident, name: 'Losartana')
      create(:medication_prescription, resident: other, name: 'Dipirona')
      create(:resident_allergy, resident: resident, substance: 'Penicilina')
      create(:resident_allergy, resident: other, substance: 'Látex')

      get resident_medication_prescriptions_path(resident)

      expect(response.body).to include('Maria Medicada', 'Losartana', 'Penicilina')
      expect(response.body).not_to include('Dipirona', 'Látex')
    end

    it 'renders the allergy form labels in pt-BR' do
      sign_in nurse

      get resident_medication_prescriptions_path(resident)

      expect(response.body).to include('Substância', 'Gravidade', 'Reação')
    end
  end

  describe 'GET /residents/:resident_id/medication_prescriptions/new' do
    it 'renders the prescription form with the source document field' do
      sign_in nurse

      get new_resident_medication_prescription_path(resident)

      expect(response.body).to include('Documento de origem', 'Alta vigilância', 'Horário')
    end
  end

  describe 'POST /residents/:resident_id/medication_prescriptions' do
    it 'creates a prescription with schedules for the resident' do
      sign_in nurse

      expect do
        post resident_medication_prescriptions_path(resident), params: valid_params
      end.to change(MedicationPrescription, :count).by(1)
        .and change(MedicationSchedule, :count).by(2)

      prescription = MedicationPrescription.last
      expect(prescription.resident).to eq(resident)
      expect(prescription.prescribed_by).to eq(nurse)
      expect(prescription).to be_high_alert
      expect(prescription.source_document).to eq('Prescrição médica de 13/12/2026 - CRM 12345')
      expect(prescription.schedules.map { |schedule| schedule.time_of_day.strftime('%H:%M') })
        .to contain_exactly('08:00', '20:00')
      expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
    end

    it 're-renders the form without schedules' do
      sign_in nurse
      params = valid_params.deep_merge(medication_prescription: { schedules_attributes: { '0' => { time_of_day: '' },
                                                                                       '1' => { time_of_day: '' } } })

      expect do
        post resident_medication_prescriptions_path(resident), params: params
      end.not_to change(MedicationPrescription, :count)

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Horário')
    end

    it 'denies a caregiver' do
      sign_in caregiver

      expect do
        post resident_medication_prescriptions_path(resident), params: valid_params
      end.not_to change(MedicationPrescription, :count)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET /residents/:resident_id/medication_prescriptions/:id' do
    it 'shows the prescription with its schedules' do
      sign_in manager
      prescription = create(:medication_prescription, resident: resident)

      get resident_medication_prescription_path(resident, prescription)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Losartana', '50 mg', '08:00')
    end

    it 'shows the administrations and the allergy alert' do
      sign_in nurse
      create(:resident_allergy, resident: resident, substance: 'Penicilina')
      prescription = create(:medication_prescription, resident: resident)
      create(:medication_administration, medication_prescription: prescription,
                                         status: :refused, reason: 'Recusou a medicação')

      get resident_medication_prescription_path(resident, prescription)

      expect(response.body).to include('Penicilina', 'Recusou a medicação')
    end

    it 'flags a high alert administration awaiting the second check' do
      sign_in nurse
      prescription = create(:medication_prescription, :high_alert, resident: resident)
      create(:medication_administration, medication_prescription: prescription)

      get resident_medication_prescription_path(resident, prescription)

      expect(response.body).to include('Alta vigilância', 'Aguardando dupla checagem')
    end
  end

  describe 'PATCH /residents/:resident_id/medication_prescriptions/:id/discontinue' do
    it 'discontinues the prescription with a reason' do
      sign_in manager
      prescription = create(:medication_prescription, resident: resident)

      patch discontinue_resident_medication_prescription_path(resident, prescription),
            params: { discontinued_reason: 'Suspensa pela enfermagem' }

      expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
      prescription.reload
      expect(prescription).not_to be_active
      expect(prescription.discontinued_by).to eq(manager)
      expect(prescription.discontinued_reason).to eq('Suspensa pela enfermagem')
    end

    it 'requires a reason' do
      sign_in nurse
      prescription = create(:medication_prescription, resident: resident)

      patch discontinue_resident_medication_prescription_path(resident, prescription)

      expect(response).to redirect_to(resident_medication_prescription_path(resident, prescription))
      expect(prescription.reload).to be_active
    end
  end
end
