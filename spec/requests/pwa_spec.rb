require 'rails_helper'

RSpec.describe 'PWA', type: :request do
  describe 'GET /manifest' do
    it 'renders the MedieNote manifest' do
      get pwa_manifest_path(format: :json)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/json')
      expect(response.parsed_body).to include('name' => 'MedieNote', 'start_url' => '/', 'display' => 'standalone')
    end
  end

  describe 'GET /service-worker' do
    it 'serves a versioned public shell precache' do
      get pwa_service_worker_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('const CACHE_NAME = `medienote-shell-')
      expect(response.body).to include('/offline.html')
    end

    it 'keeps navigations and offline data network-only' do
      get pwa_service_worker_path

      expect(response.body).to include('request.mode === "navigate"')
      expect(response.body).not_to include('/api/v1/offline')
      expect(response.body).not_to include('caches.match(request).then((cached) => cached || fetch(request))')
    end
  end

  it 'links the manifest in the application layout' do
    get root_path

    expect(response.body).to include('rel="manifest"')
  end

  it 'links the manifest in the auth layout' do
    get new_user_session_path

    expect(response.body).to include('rel="manifest"')
  end
end
