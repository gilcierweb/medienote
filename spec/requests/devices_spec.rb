require 'rails_helper'

RSpec.describe 'Devices', type: :request do
  let(:user) { create(:user, :nurse) }
  let(:manager) { create(:user, :manager) }
  let(:secret) { 'device-secret' }
  let(:device_params) { { device: { device_id: SecureRandom.uuid, secret: secret } } }

  describe 'access control' do
    it 'redirects anonymous visitors to sign in' do
      get devices_path

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'GET /devices' do
    it 'lists only the current user devices' do
      own_device = create(:device, user: user)
      other_device = create(:device)
      sign_in user

      get devices_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(own_device.device_id)
      expect(response.body).not_to include(other_device.device_id)
    end

    it 'lets an admin see every device' do
      admin = create(:user, :admin)
      other_device = create(:device)
      sign_in admin

      get devices_path

      expect(response.body).to include(other_device.device_id)
    end

    it 'confirms before revoking a device' do
      create(:device, user: user)
      sign_in user

      get devices_path

      expect(response.body).not_to include('data-turbo-confirm')
      expect(response.body).to include('aria-haspopup="dialog"')
      expect(response.body).to include('data-overlay="#confirm-')
      expect(response.body).to include('role="dialog"')
    end
  end

  describe 'POST /devices' do
    it 'binds the device to the current user storing only the digest' do
      sign_in user

      expect { post devices_path, params: device_params, as: :json }.to change(user.devices, :count).by(1)

      device = user.devices.last
      expect(device.secret_digest).to eq(Device.digest(secret))
      expect(device.secret_digest).not_to eq(secret)
      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to include('device_id' => device.device_id)
      expect(response.body).not_to include(secret)
    end

    it 'rejects a missing secret' do
      sign_in user

      expect do
        post devices_path, params: { device: { device_id: SecureRandom.uuid } }, as: :json
      end.not_to change(Device, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'rejects a duplicated device_id' do
      existing_device = create(:device)
      sign_in user

      expect do
        post devices_path, params: { device: { device_id: existing_device.device_id, secret: secret } }, as: :json
      end.not_to change(Device, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'DELETE /devices/:id' do
    it 'revokes the current user device' do
      device = create(:device, user: user)
      sign_in user

      delete device_path(device)

      expect(device.reload.revoked_at).to be_present
      expect(response).to redirect_to(devices_path)
    end

    it 'denies revoking another user device for a nurse' do
      device = create(:device)
      sign_in user

      delete device_path(device)

      expect(device.reload.revoked_at).to be_nil
      expect(response).to redirect_to(root_path)
    end

    it 'lets a manager revoke another user device' do
      device = create(:device)
      sign_in manager

      delete device_path(device)

      expect(device.reload.revoked_at).to be_present
    end
  end
end
