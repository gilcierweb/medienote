require 'rails_helper'

RSpec.describe 'Residents', type: :request do
  let(:manager) { create(:user, :manager) }
  let(:nurse) { create(:user, :nurse) }

  def listed_resident_names
    Nokogiri::HTML(response.body).css('#residents a.resident-name').map(&:text)
  end

  let(:valid_params) do
    {
      resident: {
        full_name: 'Ana Synthetic',
        birth_date: '1950-01-01',
        admission_on: '2024-01-01',
        room_number: '201',
        status: 'active'
      }
    }
  end

  describe 'access control' do
    it 'redirects anonymous visitors to sign in' do
      get residents_path

      expect(response).to redirect_to(new_user_session_path)
    end

    it 'lets nurse read the list' do
      sign_in nurse

      get residents_path

      expect(response).to have_http_status(:ok)
    end

    it 'denies nurse creating a resident' do
      sign_in nurse

      expect { post residents_path, params: valid_params }.not_to change(Resident, :count)
      expect(response).to redirect_to(root_path)
    end

    it 'denies caregiver updating a resident' do
      caregiver = create(:user, :caregiver)
      resident = create(:resident)
      sign_in caregiver

      patch resident_path(resident), params: { resident: { room_number: '999' } }

      expect(response).to redirect_to(root_path)
      expect(resident.reload.room_number).not_to eq('999')
    end
  end

  describe 'GET /residents' do
    it 'filters by name and status, preserving filters across pages' do
      sign_in manager
      create_list(:resident, 12, full_name: 'Filtro Ativo', status: :active)
      create(:resident, full_name: 'Filtro Ativo', status: :archived)
      create(:resident, full_name: 'Outro Nome', status: :active)

      get residents_path, params: { q: 'Filtro Ativo', status: 'active' }

      expect(response).to have_http_status(:ok)
      expect(listed_resident_names.size).to eq(10)
      expect(response.body).to include('page=2')
      expect(response.body).to include('q=Filtro+Ativo')

      get residents_path, params: { q: 'Filtro Ativo', status: 'active', page: 2 }

      expect(listed_resident_names.size).to eq(2)
      expect(listed_resident_names).to all(eq('Filtro Ativo'))
    end

    it 'renders the pagination as markup in pt-BR, not escaped text' do
      sign_in manager
      create_list(:resident, 11)

      get residents_path

      expect(response.body).to include('<nav class="pagy series-nav"')
      expect(response.body).to include('aria-label="Páginas"')
      expect(response.body).not_to include('&lt;nav')
    end

    it 'uses the singular pagination label on a single page' do
      sign_in manager
      create(:resident)

      get residents_path

      expect(response.body).to include('aria-label="Página"')
    end

    it 'scopes filtering and pagination to the results frame' do
      sign_in manager
      create_list(:resident, 11)

      get residents_path

      expect(response.body).to include('turbo-frame id="residents_results"')
      expect(response.body).to include('data-turbo-frame="residents_results"')
      expect(response.body).to include('data-turbo-action="advance"')
      expect(Nokogiri::HTML(response.body).css('nav.pagy a[data-turbo-frame="residents_results"]')).not_to be_empty
      expect(Nokogiri::HTML(response.body).css('#residents a[data-turbo-frame="_top"]').size).to be >= 2
    end

    it 'does not show residents of another status when filtering' do
      sign_in manager
      create(:resident, full_name: 'Ativo Um', status: :active)
      create(:resident, full_name: 'Arquivado Um', status: :archived)

      get residents_path, params: { status: 'archived' }

      expect(response.body).to include('Arquivado Um')
      expect(response.body).not_to include('Ativo Um')
    end
  end

  describe 'GET /residents/:public_uuid' do
    it 'finds the resident by public_uuid' do
      sign_in nurse
      resident = create(:resident)

      get resident_path(resident)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(resident.full_name)
    end

    it 'does not expose the resident by bigint id' do
      sign_in nurse
      resident = create(:resident)

      get "/residents/#{resident.id}"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /residents' do
    it 'creates a resident as manager' do
      sign_in manager

      expect { post residents_path, params: valid_params }.to change(Resident, :count).by(1)

      resident = Resident.last
      expect(response).to redirect_to(resident_path(resident))
      expect(resident.full_name).to eq('Ana Synthetic')
    end

    it 'rejects a future birth date' do
      sign_in manager
      params = { resident: valid_params[:resident].merge(birth_date: (Date.current + 1.day).to_s) }

      expect { post residents_path, params: params }.not_to change(Resident, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'rejects a photo on create because consent needs a resident first' do
      sign_in manager
      params = { resident: valid_params[:resident].merge(
        photo: Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/photo.png'), 'image/png')
      ) }

      expect { post residents_path, params: params }.not_to change(Resident, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH /residents/:public_uuid' do
    it 'updates as manager' do
      sign_in manager
      resident = create(:resident)

      patch resident_path(resident), params: { resident: { room_number: '305' } }

      expect(response).to redirect_to(resident_path(resident))
      expect(resident.reload.room_number).to eq('305')
    end

    it 'accepts a photo with recorded consent' do
      sign_in manager
      resident = create(:resident)
      create(:consent, subject: resident)

      patch resident_path(resident), params: { resident: {
        photo: Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/photo.png'), 'image/png')
      } }

      expect(response).to redirect_to(resident_path(resident))
      expect(resident.reload.photo).to be_attached
    end

    it 'rejects a photo without recorded consent' do
      sign_in manager
      resident = create(:resident)

      patch resident_path(resident), params: { resident: {
        photo: Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/photo.png'), 'image/png')
      } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(resident.reload.photo).not_to be_attached
    end

    it 'rejects a photo with disallowed content even with consent' do
      sign_in manager
      resident = create(:resident)
      create(:consent, subject: resident)

      patch resident_path(resident), params: { resident: {
        photo: Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files/document.svg'), 'image/png')
      } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(resident.reload.photo).not_to be_attached
    end

    it 'archives without destroying the record' do
      sign_in manager
      resident = create(:resident)

      patch resident_path(resident), params: { resident: { status: 'archived' } }

      expect(resident.reload).to be_archived
      expect(Resident.exists?(resident.id)).to be(true)
    end
  end

  it 'does not expose a destroy route' do
    expect { Rails.application.routes.recognize_path('/residents/any', method: :delete) }
      .to raise_error(ActionController::RoutingError)
  end
end
