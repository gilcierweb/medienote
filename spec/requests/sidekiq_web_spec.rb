require 'rails_helper'

RSpec.describe 'Sidekiq web panel', type: :request do
  it 'redirects anonymous visitors to sign in' do
    get '/sidekiq'
    follow_redirect!

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Entrar')
  end

  it 'forbids a nurse' do
    sign_in create(:user, :nurse)

    get '/sidekiq'

    expect(response).to have_http_status(:not_found)
  end

  it 'allows an admin' do
    sign_in create(:user, :admin)

    get '/sidekiq'

    expect(response).to have_http_status(:ok)
  end
end
