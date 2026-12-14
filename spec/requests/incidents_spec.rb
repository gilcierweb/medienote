require 'rails_helper'

RSpec.describe 'Incidents', type: :request do
  it 'lists incidents for a nurse' do
    incident = create(:daily_record_incident)
    sign_in create(:user, :nurse)

    get incidents_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(incident.daily_record.resident.full_name)
  end

  it 'denies a family user' do
    sign_in create(:user, :family)

    get incidents_path

    expect(response).to redirect_to(root_path)
  end
end
