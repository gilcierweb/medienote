require 'rails_helper'

RSpec.describe 'AccessLogs', type: :request do
  let(:manager) { create(:user, :manager) }

  it 'lists the read accesses for a manager' do
    sign_in manager
    create(:access_log, user: manager, resource: create(:resident))
    create(:access_log, user: manager, resource: create(:daily_record))

    get access_logs_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(manager.email)
    expect(response.body).to include('Residente')
  end

  it 'forbids a nurse' do
    sign_in create(:user, :nurse)

    get access_logs_path

    expect(response).to redirect_to(root_path)
  end
end
