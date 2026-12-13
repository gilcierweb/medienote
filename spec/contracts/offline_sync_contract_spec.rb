require 'rails_helper'

RSpec.describe 'Offline sync contract', type: :request do
  let(:contract) { YAML.load_file(Rails.root.join('docs/contracts/offline-sync.openapi.yaml')) }
  let(:schemas) { contract.dig('components', 'schemas') }
  let(:user) { create(:user, :nurse) }
  let(:device) { create(:device, user: user) }
  let(:resident) { create(:resident) }
  let(:headers) { { 'X-Device-Id' => device.device_id, 'X-Device-Secret' => 'device-secret' } }
  let(:recorded_on) { Date.new(2026, 12, 13) }

  before { sign_in user }

  def expect_within(schema_name, payload)
    schema = schemas.fetch(schema_name)

    expect(schema.fetch('required') - payload.keys).to be_empty
    expect(payload.keys - schema.fetch('properties').keys).to be_empty
  end

  it 'keeps the round package response within the contract' do
    create(:resident, status: :active)
    post api_v1_offline_round_packages_path,
         params: { device_id: device.device_id, recorded_on: recorded_on },
         headers: headers, as: :json

    body = response.parsed_body
    expect_within('RoundPackage', body)
    expect_within('OfflineResident', body['residents'].first)
  end

  it 'keeps mutation results within the contract' do
    record = create(:daily_record, resident: resident, recorded_on: recorded_on, author: user)
    mutation = {
      client_mutation_id: SecureRandom.uuid,
      action: 'update_daily_record',
      resident_uuid: resident.public_uuid,
      client_uuid: record.client_uuid,
      base_lock_version: record.lock_version,
      recorded_on: recorded_on.iso8601,
      client_created_at: Time.current.iso8601,
      values: { status: 'draft', appetite_status: 'good', hydration_status: 'adequate', hygiene_status: 'performed',
                sleep_status: 'restful', mood_status: 'calm', elimination_status: 'normal', incidents: [] }
    }

    post api_v1_offline_synchronizations_path,
         params: { device_id: device.device_id, mutations: [ mutation ] },
         headers: headers, as: :json

    body = response.parsed_body
    expect_within('SynchronizationResponse', body)
    result = body['results'].first
    expect_within('MutationResult', result)
    expect(schemas.dig('MutationResult', 'properties', 'status', 'enum')).to include(result['status'])
  end

  it 'keeps conflict results within the contract' do
    record = create(:daily_record, resident: resident, recorded_on: recorded_on, author: user)
    base = record.lock_version
    record.update!(mood_status: :sad)
    mutation = {
      client_mutation_id: SecureRandom.uuid,
      action: 'update_daily_record',
      resident_uuid: resident.public_uuid,
      client_uuid: record.client_uuid,
      base_lock_version: base,
      recorded_on: recorded_on.iso8601,
      client_created_at: Time.current.iso8601,
      values: { status: 'draft', appetite_status: 'good', hydration_status: 'adequate', hygiene_status: 'performed',
                sleep_status: 'restful', mood_status: 'calm', elimination_status: 'normal', incidents: [] }
    }

    post api_v1_offline_synchronizations_path,
         params: { device_id: device.device_id, mutations: [ mutation ] },
         headers: headers, as: :json

    result = response.parsed_body['results'].first
    expect(result['status']).to eq('conflict')
    expect_within('MutationResult', result)
    expect_within('Error', result['error'])
    expect_within('ServerDailyRecord', result['server_record'])
    expect_within('DailyRecordInput', result.dig('server_record', 'values'))
  end

  it 'keeps medication administration results within the contract' do
    prescription = create(:medication_prescription, resident: resident)
    mutation = {
      client_mutation_id: SecureRandom.uuid,
      action: 'create_medication_administration',
      resident_uuid: resident.public_uuid,
      client_uuid: SecureRandom.uuid,
      medication_prescription_uuid: prescription.client_uuid,
      scheduled_at: Time.zone.local(2026, 12, 13, 8, 0).iso8601,
      administered_at: Time.zone.local(2026, 12, 13, 8, 10).iso8601,
      status: 'administered',
      reason: nil
    }

    post api_v1_offline_synchronizations_path,
         params: { device_id: device.device_id, mutations: [ mutation ] },
         headers: headers, as: :json

    body = response.parsed_body
    expect_within('SynchronizationResponse', body)
    result = body['results'].first
    expect_within('MutationResult', result)
    expect(result['status']).to eq('applied')
  end
end
