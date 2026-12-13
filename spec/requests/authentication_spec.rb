require 'rails_helper'

RSpec.describe 'Authentication', type: :request do
  it 'redirects anonymous visitors to sign in' do
    get admin_users_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it 'renders the sign in page inside the auth layout' do
    get new_user_session_path

    expect(response.body).to include('id="auth-card"')
    expect(response.body).not_to include(I18n.t('navigation.primary'))
  end

  it 'renders the password recovery page in pt-BR' do
    get new_user_password_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Recuperar senha')
  end

  it 'renders the unlock page in pt-BR' do
    get new_user_unlock_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Reenviar instruções de desbloqueio')
  end

  it 'does not expose a public registration route' do
    expect { Rails.application.routes.recognize_path('/users/sign_up', method: :get) }
      .to raise_error(ActionController::RoutingError)
  end

  it 'signs in a valid user and redirects to the dashboard' do
    user = create(:user)

    post user_session_path, params: { user: { email: user.email, password: 'password123' } }

    expect(response).to redirect_to(dashboard_path)
  end

  it 'rejects invalid credentials with a generic error' do
    user = create(:user)

    post user_session_path, params: { user: { email: user.email, password: 'wrong-password' } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include(I18n.t('devise.failure.invalid', authentication_keys: 'Email'))
  end
end
