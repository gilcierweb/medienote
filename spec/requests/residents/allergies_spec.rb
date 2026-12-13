require 'rails_helper'

RSpec.describe 'Residents::Allergies', type: :request do
  let(:resident) { create(:resident) }
  let(:nurse) { create(:user, :nurse) }
  let(:caregiver) { create(:user, :caregiver) }
  let(:valid_params) { { resident_allergy: { substance: 'Dipirona', severity: 'severe', reaction: 'Anafilaxia' } } }

  describe 'POST /residents/:resident_id/allergies' do
    it 'creates the allergy for the resident' do
      sign_in nurse

      expect do
        post resident_allergies_path(resident), params: valid_params
      end.to change(ResidentAllergy, :count).by(1)

      expect(ResidentAllergy.last).to have_attributes(resident: resident, substance: 'Dipirona', severity: 'severe')
      expect(response).to redirect_to(resident_medication_prescriptions_path(resident))
    end

    it 'rejects a blank substance' do
      sign_in nurse

      expect do
        post resident_allergies_path(resident), params: { resident_allergy: { substance: '' } }
      end.not_to change(ResidentAllergy, :count)

      expect(response).to redirect_to(resident_medication_prescriptions_path(resident))
      expect(flash[:alert]).to include('Substância')
    end

    it 'denies a caregiver' do
      sign_in caregiver

      expect do
        post resident_allergies_path(resident), params: valid_params
      end.not_to change(ResidentAllergy, :count)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'DELETE /residents/:resident_id/allergies/:id' do
    it 'removes the allergy of the resident' do
      sign_in nurse
      allergy = create(:resident_allergy, resident: resident)

      expect do
        delete resident_allergy_path(resident, allergy)
      end.to change(ResidentAllergy, :count).by(-1)

      expect(response).to redirect_to(resident_medication_prescriptions_path(resident))
    end

    it 'does not remove an allergy of another resident' do
      sign_in nurse
      allergy = create(:resident_allergy)

      delete resident_allergy_path(resident, allergy)

      expect(response).to have_http_status(:not_found)
      expect(ResidentAllergy.exists?(allergy.id)).to be(true)
    end
  end
end
