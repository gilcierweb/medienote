require 'rails_helper'

RSpec.describe 'Offline synchronizations', type: :request do
  let(:user) { create(:user, :nurse) }
  let(:device) { create(:device, user: user) }
  let(:resident) { create(:resident) }
  let!(:shift) { create(:shift, name: 'Manhã', position: 0) }
  let(:headers) { { 'X-Device-Id' => device.device_id, 'X-Device-Secret' => 'device-secret' } }
  let(:recorded_on) { Date.new(2026, 12, 13) }
  let(:values) do
    { status: 'draft', appetite_status: 'good', hydration_status: 'adequate', hygiene_status: 'performed',
      sleep_status: 'restful', mood_status: 'calm', elimination_status: 'normal', incidents: [] }
  end
  let(:mutation) do
    { client_mutation_id: SecureRandom.uuid, action: 'create_daily_record', resident_uuid: resident.public_uuid,
      client_uuid: SecureRandom.uuid, recorded_on: recorded_on.iso8601,
      client_created_at: Time.current.iso8601, values: values }
  end

  def post_sync(mutations)
    post api_v1_offline_synchronizations_path,
         params: { device_id: device.device_id, mutations: mutations },
         headers: headers,
         as: :json
  end

  def result
    response.parsed_body['results'].first
  end

  before { sign_in user }

  it 'applies a create with the session author and its incidents' do
    incident = { client_uuid: SecureRandom.uuid, occurred_at: Time.current.iso8601, severity: 'medium', description: 'Queda leve' }
    expect { post_sync([ mutation.merge(values: values.merge(incidents: [ incident ])) ]) }.to change(DailyRecord, :count).by(1)

    expect(result).to include('status' => 'applied', 'client_uuid' => mutation[:client_uuid], 'lock_version' => 0)
    record = DailyRecord.last
    expect(record.author).to eq(user)
    expect(record.appetite_status).to eq('good')
    expect(record.daily_record_incidents.map(&:severity)).to eq(%w[medium])
  end

  it 'returns duplicate for a repeated identical mutation' do
    post_sync([ mutation ])

    expect { post_sync([ mutation ]) }.not_to change(DailyRecord, :count)
    expect(result['status']).to eq('duplicate')
  end

  it 'rejects the same mutation id with a different payload' do
    post_sync([ mutation ])

    post_sync([ mutation.merge(values: values.merge(mood_status: 'sad')) ])

    expect(result['status']).to eq('rejected')
    expect(result.dig('error', 'code')).to eq('duplicate_mutation_payload_mismatch')
  end

  it 'applies an update and increments lock_version' do
    record = create(:daily_record, resident: resident, recorded_on: recorded_on, author: user)
    update = mutation.merge(action: 'update_daily_record', client_uuid: record.client_uuid,
                            base_lock_version: record.lock_version, values: values.merge(mood_status: 'sad'))

    post_sync([ update ])

    expect(result).to include('status' => 'applied', 'lock_version' => record.lock_version + 1)
    expect(record.reload.mood_status).to eq('sad')
  end

  it 'returns conflict without overwriting a stale base_lock_version' do
    record = create(:daily_record, resident: resident, recorded_on: recorded_on, author: user)
    base = record.lock_version
    record.update!(mood_status: :sad)
    update = mutation.merge(action: 'update_daily_record', client_uuid: record.client_uuid,
                            base_lock_version: base, values: values.merge(mood_status: 'anxious'))

    post_sync([ update ])

    expect(result['status']).to eq('conflict')
    expect(result.dig('server_record', 'lock_version')).to eq(record.lock_version)
    expect(result.dig('server_record', 'values', 'mood_status')).to eq('sad')
    expect(record.reload.mood_status).to eq('sad')
  end

  it 'rejects an offline delete action' do
    post_sync([ mutation.merge(action: 'delete_daily_record') ])

    expect(result['status']).to eq('rejected')
    expect(result.dig('error', 'code')).to eq('unsupported_action')
  end

  it 'rejects a device from another user' do
    other_device = create(:device)
    headers.replace('X-Device-Id' => other_device.device_id, 'X-Device-Secret' => 'device-secret')

    post_sync([ mutation ])

    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body['code']).to eq('device_user_mismatch')
  end

  it 'requires an authenticated session' do
    sign_out user

    post_sync([ mutation ])

    expect(response).to have_http_status(:unauthorized)
    expect(response.parsed_body['code']).to eq('unauthenticated')
  end

  it 'rejects a payload outside the contract without applying anything' do
    expect do
      post_sync([ mutation.merge(author_id: user.id) ])
    end.not_to change(DailyRecord, :count)

    expect(result['status']).to eq('rejected')
    expect(result.dig('error', 'code')).to eq('invalid_payload')
  end

  it 'applies the incident notes sent by the client' do
    post_sync([ mutation.merge(values: values.merge(incident_notes: 'Observação de intercorrência')) ])

    expect(result['status']).to eq('applied')
    expect(DailyRecord.last.incident_notes).to eq('Observação de intercorrência')
  end

  describe 'medication administration mutations' do
    let(:prescription) { create(:medication_prescription, resident: resident) }
    let(:administration_mutation) do
      {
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
    end

    it 'applies an administration with the session author' do
      expect { post_sync([ administration_mutation ]) }.to change(MedicationAdministration, :count).by(1)

      expect(result['status']).to eq('applied')
      administration = MedicationAdministration.last
      expect(administration.administered_by).to eq(user)
      expect(administration.client_uuid).to eq(administration_mutation[:client_uuid])
    end

    it 'returns duplicate for a repeated identical administration' do
      post_sync([ administration_mutation ])

      expect { post_sync([ administration_mutation ]) }.not_to change(MedicationAdministration, :count)
      expect(result['status']).to eq('duplicate')
    end

    it 'rejects a refused administration without a reason' do
      expect do
        post_sync([ administration_mutation.merge(status: 'refused', reason: '') ])
      end.not_to change(MedicationAdministration, :count)

      expect(result['status']).to eq('rejected')
      expect(result.dig('error', 'code')).to eq('validation_failed')
    end

    it 'rejects a prescription of another resident' do
      other = create(:medication_prescription)

      expect do
        post_sync([ administration_mutation.merge(medication_prescription_uuid: other.client_uuid) ])
      end.not_to change(MedicationAdministration, :count)

      expect(result.dig('error', 'code')).to eq('validation_failed')
    end
  end
end
