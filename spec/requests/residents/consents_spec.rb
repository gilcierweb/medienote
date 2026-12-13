require 'rails_helper'

RSpec.describe 'Residents::Consents', type: :request do
  let(:resident) { create(:resident) }
  let(:manager) { create(:user, :manager) }
  let(:valid_params) do
    { consent: { purpose: 'photo', legal_basis: 'consent', evidence: 'Termo assinado', version: '1.0' } }
  end

  describe 'POST /residents/:resident_id/consents' do
    it 'records the consent for the resident' do
      sign_in manager

      expect do
        post resident_consents_path(resident), params: valid_params
      end.to change(Consent, :count).by(1)

      consent = Consent.last
      expect(consent).to have_attributes(subject: resident, granted_by: manager, purpose: 'photo',
                                        legal_basis: 'consent')
      expect(consent.granted_at).to be_present
      expect(response).to redirect_to(resident_data_subject_requests_path(resident))
    end

    it 'denies a nurse' do
      sign_in create(:user, :nurse)

      expect do
        post resident_consents_path(resident), params: valid_params
      end.not_to change(Consent, :count)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'PATCH /residents/:resident_id/consents/:id/revoke' do
    it 'revokes without deleting the history' do
      sign_in manager
      consent = create(:consent, subject: resident)

      patch revoke_resident_consent_path(resident, consent)

      expect(consent.reload.revoked_at).to be_present
      expect(Consent.exists?(consent.id)).to be(true)
      expect(response).to redirect_to(resident_data_subject_requests_path(resident))
    end

    it 'does not revoke a consent of another resident' do
      sign_in manager
      consent = create(:consent)

      patch revoke_resident_consent_path(resident, consent)

      expect(response).to have_http_status(:not_found)
      expect(consent.reload.revoked_at).to be_nil
    end
  end
end
