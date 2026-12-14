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

    it 'ignores accents when searching by name' do
      sign_in manager
      create(:resident, full_name: 'José Accentado')

      get residents_path, params: { q: 'Jose' }

      expect(listed_resident_names).to eq([ 'José Accentado' ])
    end

    it 'treats search wildcards literally' do
      sign_in manager
      create(:resident, full_name: 'Maria Literal')

      get residents_path, params: { q: '%' }

      expect(listed_resident_names).to be_empty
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

  describe 'resident cockpit' do
    let(:resident) { create(:resident) }
    let(:shift) { create(:shift) }

    before do
      shift
      sign_in nurse
      travel_to Time.zone.parse('2026-12-13 10:00')
    end

    after { travel_back }

    it 'offers starting the round when the current shift has no record' do
      get resident_path(resident)

      expect(response.body).to include('Iniciar ronda')
      expect(response.body).to include(new_daily_record_path(resident: resident))
    end

    it 'offers continuing a draft round' do
      record = create(:daily_record, resident: resident, shift: shift, author: nurse)

      get resident_path(resident)

      expect(response.body).to include('Continuar ronda')
      expect(response.body).to include(edit_daily_record_path(record))
    end

    it 'shows the round as completed' do
      create(:daily_record, :completed, resident: resident, shift: shift, author: nurse)

      get resident_path(resident)

      expect(response.body).to include('concluída em')
      expect(response.body).not_to include('Iniciar ronda')
    end

    it 'does not offer a round for an inactive resident' do
      resident.update!(status: :inactive)

      get resident_path(resident)

      expect(response.body).not_to include('Iniciar ronda')
      expect(response.body).to include('Inativo')
    end

    it 'summarizes the last completed round without clinical notes' do
      create(:daily_record, :completed, resident: resident, shift: shift, author: nurse,
                                        recorded_on: Date.current - 1, appetite_status: :good,
                                        general_notes: 'NOTA-SENSIVEL')

      get resident_path(resident)

      expect(response.body).to include('Bom')
      expect(response.body).not_to include('NOTA-SENSIVEL')
    end

    it 'lists allergies, active medications and recent incidents without their text' do
      create(:resident_allergy, resident: resident, substance: 'Dipirona', severity: :severe)
      create(:medication_prescription, resident: resident, name: 'Losartana Ativa')
      record = create(:daily_record, resident: resident, shift: shift, author: nurse)
      create(:daily_record_incident, daily_record: record, severity: :medium,
                                     description: 'DESCRICAO-NAO-MOSTRAR')

      get resident_path(resident)

      expect(response.body).to include('Dipirona')
      expect(response.body).to include('Losartana Ativa')
      expect(response.body).to include('Média')
      expect(response.body).not_to include('DESCRICAO-NAO-MOSTRAR')
    end

    it 'renders translated labels instead of raw translation hashes' do
      get resident_path(resident)

      expect(response.body).not_to include('{title:')
    end

    it 'hides the allergies block from roles that cannot read allergies' do
      create(:resident_allergy, resident: resident, substance: 'Dipirona')
      sign_in create(:user, :caregiver)

      get resident_path(resident)

      expect(response.body).not_to include('Dipirona')
    end
  end

  describe 'resident sections navigation' do
    let(:resident) { create(:resident) }

    def section_labels
      Nokogiri::HTML(response.body).css('nav[aria-label="Seções do residente"] a').map { |link| link.text.squish }
    end

    it 'shows every section as visible navigation for managers instead of a hidden menu' do
      sign_in manager

      get resident_path(resident)

      expect(section_labels).to eq([ 'Visão geral', 'Medicações', 'Família', 'Privacidade', 'Histórico mensal' ])
      expect(response.body).not_to include('Mais ações')
      expect(Nokogiri::HTML(response.body).at_css('nav[aria-label="Seções do residente"] a[aria-current="page"]').text.squish)
        .to eq('Visão geral')
    end

    it 'hides sections the signed-in role cannot access' do
      sign_in nurse

      get resident_path(resident)

      expect(section_labels).to eq([ 'Visão geral', 'Medicações', 'Histórico mensal' ])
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
