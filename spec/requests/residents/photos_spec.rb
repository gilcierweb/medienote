require 'rails_helper'

RSpec.describe 'Residents::Photos', type: :request do
  let(:nurse) { create(:user, :nurse) }
  let(:resident) { create(:resident, :with_photo) }

  it 'redirects anonymous visitors to sign in' do
    get resident_photo_path(resident)

    expect(response).to redirect_to(new_user_session_path)
  end

  it 'delivers the photo to an authorized user without public caching' do
    sign_in nurse

    get resident_photo_path(resident)

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq('image/png')
    expect(response.headers['Cache-Control']).to include('private', 'no-store')
    expect(response.body.bytesize).to be > 0
  end

  it 'redirects with an alert when the resident has no photo' do
    sign_in nurse
    resident_without_photo = create(:resident)

    get resident_photo_path(resident_without_photo)

    expect(response).to redirect_to(resident_path(resident_without_photo))
  end

  it 'does not expose the default Active Storage blob routes' do
    expect { Rails.application.routes.recognize_path('/rails/active_storage/blobs/redirect/abc/photo.png') }
      .to raise_error(ActionController::RoutingError)
  end
end
