require 'rails_helper'

RSpec.describe 'Offline round packages', type: :request do
  let(:user) { create(:user, :nurse) }
  let(:device) { create(:device, user: user) }
  let(:headers) { { 'X-Device-Id' => device.device_id, 'X-Device-Secret' => 'device-secret' } }
  let(:recorded_on) { Date.new(2026, 12, 13) }

  def post_package(device_id: device.device_id, extra_headers: {})
    post api_v1_offline_round_packages_path,
         params: { device_id: device_id, recorded_on: recorded_on },
         headers: headers.merge(extra_headers),
         as: :json
  end

  it 'requires an authenticated session' do
    post_package

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body['code']).to eq('unauthenticated')
  end

  it 'returns active residents with the daily record of the day and no photos' do
    sign_in user
    resident = create(:resident, status: :active, full_name: 'Pacote Synthetic')
    create(:resident, status: :archived)
    record = create(:daily_record, resident: resident, recorded_on: recorded_on, author: user)

    post_package

    expect(response).to have_http_status(:ok)
    body = response.parsed_body
    expect(body.keys).to contain_exactly('package_id', 'recorded_on', 'generated_at', 'expires_at', 'residents')
    expect(body['recorded_on']).to eq(recorded_on.iso8601)
    expect(Time.zone.parse(body['expires_at'])).to be_within(1.minute).of(24.hours.from_now)

    expect(body['residents'].size).to eq(1)
    entry = body['residents'].first
    expect(entry.keys).to contain_exactly('public_uuid', 'full_name', 'room_number', 'daily_record')
    expect(entry['public_uuid']).to eq(resident.public_uuid)
    expect(entry['daily_record']).to include('client_uuid' => record.client_uuid, 'lock_version' => record.lock_version)
    expect(entry['daily_record']['values']).to include('status' => 'draft', 'incidents' => [])
  end

  it 'rejects a revoked device' do
    sign_in user
    device.update!(revoked_at: Time.current)

    post_package

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body['code']).to eq('device_revoked')
  end

  it 'rejects a device bound to another user' do
    sign_in user
    other_device = create(:device)
    headers.replace('X-Device-Id' => other_device.device_id, 'X-Device-Secret' => 'device-secret')

    post_package(device_id: other_device.device_id)

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body['code']).to eq('device_user_mismatch')
  end

  it 'rejects a wrong device secret' do
    sign_in user

    post_package(extra_headers: { 'X-Device-Secret' => 'wrong-secret' })

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body['code']).to eq('forbidden')
  end

  it 'rejects a device_id that does not match the header' do
    sign_in user

    post_package(device_id: SecureRandom.uuid)

    expect(response).to have_http_status(:forbidden)
  end
end
