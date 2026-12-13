require 'rails_helper'

RSpec.describe 'Dashboard', type: :request do
  it 'redirects anonymous visitors to sign in' do
    get dashboard_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it 'renders for authenticated users' do
    sign_in create(:user)

    get dashboard_path

    expect(response).to have_http_status(:ok)
  end
end
