require 'rails_helper'

RSpec.describe 'Residents::DataSubjectRequests', type: :request do
  let(:resident) { create(:resident) }
  let(:manager) { create(:user, :manager) }
  let(:nurse) { create(:user, :nurse) }
  let(:data_subject_request) { create(:data_subject_request, resident: resident) }

  describe 'GET /residents/:resident_id/data_subject_requests' do
    it 'lists the requests and consents of the resident' do
      sign_in manager
      create(:data_subject_request, resident: resident, kind: :access)
      create(:consent, subject: resident, purpose: :photo)

      get resident_data_subject_requests_path(resident)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Acesso')
      expect(response.body).to include('Foto')
    end

    it 'shows the data inventory of the resident' do
      sign_in manager
      create(:daily_record, resident: resident)

      get resident_data_subject_requests_path(resident)

      expect(response.body).to include('Inventário de dados')
      expect(response.body).to include('Registros diários e aditivos')
    end

    it 'shows the DPO channel when configured' do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with('DPO_EMAIL').and_return('dpo@instituicao.test')
      sign_in manager

      get resident_data_subject_requests_path(resident)

      expect(response.body).to include('dpo@instituicao.test')
    end

    it 'denies a nurse' do
      sign_in nurse

      get resident_data_subject_requests_path(resident)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET /residents/:resident_id/data_subject_requests/new' do
    it 'renders the form' do
      sign_in manager

      get new_resident_data_subject_request_path(resident)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Novo pedido de titular')
    end
  end

  describe 'POST /residents/:resident_id/data_subject_requests' do
    it 'registers a received request' do
      sign_in manager

      expect do
        post resident_data_subject_requests_path(resident),
             params: { data_subject_request: { kind: 'correction', received_at: Time.current } }
      end.to change(DataSubjectRequest, :count).by(1)

      created = DataSubjectRequest.last
      expect(created).to have_attributes(resident: resident, kind: 'correction', status: 'received')
      expect(response).to redirect_to(resident_data_subject_request_path(resident, created))
    end

    it 're-renders the form without a kind' do
      sign_in manager

      expect do
        post resident_data_subject_requests_path(resident), params: { data_subject_request: { kind: '' } }
      end.not_to change(DataSubjectRequest, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'denies a caregiver' do
      sign_in create(:user, :caregiver)

      expect do
        post resident_data_subject_requests_path(resident), params: { data_subject_request: { kind: 'access' } }
      end.not_to change(DataSubjectRequest, :count)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'PATCH /residents/:resident_id/data_subject_requests/:id' do
    it 'records the response when fulfilling' do
      sign_in manager
      data_subject_request

      patch resident_data_subject_request_path(resident, data_subject_request),
            params: { data_subject_request: { status: 'fulfilled', response_summary: 'Dados enviados ao titular.' } }

      expect(response).to redirect_to(resident_data_subject_request_path(resident, data_subject_request))
      data_subject_request.reload
      expect(data_subject_request.status).to eq('fulfilled')
      expect(data_subject_request.response_summary).to eq('Dados enviados ao titular.')
      expect(data_subject_request.responded_at).to be_present
      expect(data_subject_request.handled_by).to eq(manager)
    end

    it 'keeps the request open without a response summary' do
      sign_in manager
      data_subject_request

      patch resident_data_subject_request_path(resident, data_subject_request),
            params: { data_subject_request: { status: 'denied' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(data_subject_request.reload.status).to eq('received')
    end

    it 'ignores blank response fields on an open request' do
      sign_in manager
      data_subject_request

      expect do
        patch resident_data_subject_request_path(resident, data_subject_request),
              params: { data_subject_request: { status: 'received', responded_at: '', response_summary: '' } }
      end.not_to change(Audited::Audit, :count)

      expect(data_subject_request.reload.response_summary).to be_nil
    end

    it 'denies a nurse' do
      sign_in nurse
      data_subject_request

      patch resident_data_subject_request_path(resident, data_subject_request),
            params: { data_subject_request: { status: 'in_review' } }

      expect(response).to redirect_to(root_path)
      expect(data_subject_request.reload.status).to eq('received')
    end
  end

  describe 'GET /residents/:resident_id/data_subject_requests/:id/export' do
    it 'downloads the complete data of the resident for an access request' do
      sign_in manager
      access_request = create(:data_subject_request, resident: resident, kind: :access)
      create(:consent, subject: resident, purpose: :photo)

      get export_resident_data_subject_request_path(resident, access_request, format: :json)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/json')
      expect(response.headers['Content-Disposition']).to include('attachment')
      body = JSON.parse(response.body)
      expect(body['resident']['full_name']).to eq(resident.full_name)
      expect(body['consents'].size).to eq(1)
      expect(AccessLog.where(resource: access_request, action: 'download')).to exist
    end

    it 'refuses to export when the request is not about access' do
      sign_in manager
      correction_request = create(:data_subject_request, resident: resident, kind: :correction)

      get export_resident_data_subject_request_path(resident, correction_request)

      expect(response).to redirect_to(resident_data_subject_request_path(resident, correction_request))
      expect(flash[:alert]).to be_present
    end

    it 'generates a readable PDF of the export' do
      sign_in manager
      access_request = create(:data_subject_request, resident: resident, kind: :access)
      allow(FerrumPdf).to receive(:render_pdf).and_return('%PDF-1.4')

      get export_resident_data_subject_request_path(resident, access_request, format: :pdf)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/pdf')
      expect(FerrumPdf).to have_received(:render_pdf)
      expect(AccessLog.where(resource: access_request, action: 'download')).to exist
    end

    it 'redirects with an alert when the PDF renderer is unavailable' do
      sign_in manager
      access_request = create(:data_subject_request, resident: resident, kind: :access)
      allow(FerrumPdf).to receive(:render_pdf).and_raise(Ferrum::Error, 'chrome unavailable')

      get export_resident_data_subject_request_path(resident, access_request, format: :pdf)

      expect(response).to redirect_to(resident_data_subject_request_path(resident, access_request))
      expect(flash[:alert]).to be_present
      expect(AccessLog.where(resource: access_request, action: 'download')).not_to exist
    end

    it 'denies a nurse' do
      sign_in nurse
      access_request = create(:data_subject_request, resident: resident, kind: :access)

      get export_resident_data_subject_request_path(resident, access_request)

      expect(response).to redirect_to(root_path)
      expect(AccessLog.where(action: 'download')).not_to exist
    end
  end
end
