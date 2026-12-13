require 'rails_helper'

RSpec.describe 'DailyRecords', type: :request do
  let(:nurse) { create(:user, :nurse) }
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident) }
  let!(:shift) { create(:shift, name: 'Manhã', position: 0) }

  let(:valid_params) do
    {
      resident: resident.public_uuid,
      daily_record: {
        appetite_status: 'good',
        hydration_status: 'adequate',
        hygiene_status: 'performed',
        sleep_status: 'restful',
        mood_status: 'calm',
        elimination_status: 'normal',
        general_notes: 'Synthetic note',
        diaper_count: 2
      }
    }
  end

  describe 'POST /daily_records' do
    it 'uses the session user as author, ignoring an injected author_id' do
      sign_in nurse

      post daily_records_path, params: valid_params.deep_merge(daily_record: { author_id: manager.id })

      expect(DailyRecord.last.author).to eq(nurse)
    end

    it 'uses the unit civil date at the day boundary' do
      sign_in nurse

      travel_to Time.zone.parse('2026-12-13 23:30') do
        post daily_records_path, params: valid_params
      end

      expect(DailyRecord.last.recorded_on).to eq(Date.new(2026, 12, 13))
    end

    it 'does not duplicate an existing record and opens it instead' do
      sign_in nurse
      existing = create(:daily_record, resident: resident, recorded_on: Date.current)

      expect { post daily_records_path, params: valid_params }.not_to change(DailyRecord, :count)
      expect(response).to redirect_to(edit_daily_record_path(existing))
    end

    it 'creates a record in another shift for the same resident and day' do
      sign_in nurse
      afternoon = create(:shift, name: 'Tarde', position: 1)
      create(:daily_record, resident: resident, shift: shift, recorded_on: Date.current)

      expect do
        post daily_records_path, params: valid_params.merge(shift_id: afternoon.id)
      end.to change(DailyRecord, :count).by(1)

      expect(DailyRecord.last.shift).to eq(afternoon)
    end

    it 'returns 422 without mutation for an invalid check value' do
      sign_in nurse

      expect do
        post daily_records_path, params: valid_params.deep_merge(daily_record: { appetite_status: 'sleeping' })
      end.not_to change(DailyRecord, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 without mutation for a negative diaper count' do
      sign_in nurse

      expect do
        post daily_records_path, params: valid_params.deep_merge(daily_record: { diaper_count: -1 })
      end.not_to change(DailyRecord, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'creates nested incidents with their own client_uuid' do
      sign_in nurse
      params = valid_params.deep_merge(
        daily_record: {
          daily_record_incidents_attributes: {
            '0' => { occurred_at: '2026-12-13T10:00', severity: 'medium', description: 'Queda sem lesão' },
            '1' => { occurred_at: '2026-12-13T08:00', severity: 'low', description: 'Recusou alimentação' }
          }
        }
      )

      expect { post daily_records_path, params: params }.to change(DailyRecordIncident, :count).by(2)

      record = DailyRecord.last
      expect(record.daily_record_incidents.map(&:client_uuid).uniq.size).to eq(2)
      expect(record.daily_record_incidents.order(:occurred_at).map(&:description))
        .to eq([ 'Recusou alimentação', 'Queda sem lesão' ])
    end

    it 'returns 422 without mutation for an invalid incident' do
      sign_in nurse
      params = valid_params.deep_merge(
        daily_record: {
          daily_record_incidents_attributes: {
            '0' => { occurred_at: '2026-12-13T10:00', severity: 'medium', description: '' }
          }
        }
      )

      expect { post daily_records_path, params: params }.not_to change(DailyRecord, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'save and advance' do
    it 'persists the current resident and opens the next active one by name' do
      sign_in nurse
      first = create(:resident, full_name: 'Ana Primeira')
      next_one = create(:resident, full_name: 'Bia Segunda')
      create(:resident, full_name: 'Carla Inativa', status: :inactive)

      post daily_records_path, params: {
        resident: first.public_uuid,
        commit: 'next',
        daily_record: valid_params[:daily_record]
      }

      expect(DailyRecord.find_by(resident: first, recorded_on: Date.current)).to be_present
      expect(response).to redirect_to(new_daily_record_path(resident: next_one.public_uuid, shift_id: shift.id))
    end

    it 'returns to the list when the last active resident is saved' do
      sign_in nurse
      last_resident = create(:resident, full_name: 'Zelia Ultima')

      post daily_records_path, params: {
        resident: last_resident.public_uuid,
        commit: 'next',
        daily_record: valid_params[:daily_record]
      }

      expect(response).to redirect_to(daily_records_path)
      expect(flash[:notice]).to eq(I18n.t('daily_records.round_complete'))
    end
  end

  describe 'PATCH /daily_records/:id' do
    it 'lets the author update their own draft' do
      sign_in nurse
      record = create(:daily_record, author: nurse)

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Updated note' } }

      expect(response).to redirect_to(daily_record_path(record))
      expect(record.reload.general_notes).to eq('Updated note')
    end

    it 'denies a caregiver updating another author draft' do
      caregiver = create(:user, :caregiver)
      record = create(:daily_record, author: nurse)
      sign_in caregiver

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Intruded' } }

      expect(response).to redirect_to(root_path)
      expect(record.reload.general_notes).not_to eq('Intruded')
    end

    it 'lets a manager update another author draft' do
      record = create(:daily_record, author: nurse)
      sign_in manager

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Reviewed' } }

      expect(record.reload.general_notes).to eq('Reviewed')
    end

    it 'denies a caregiver updating a completed record' do
      caregiver = create(:user, :caregiver)
      record = create(:daily_record, :completed, author: caregiver)
      sign_in caregiver

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Late change' } }

      expect(response).to redirect_to(root_path)
      expect(record.reload.general_notes).not_to eq('Late change')
    end

    it 'completes the record and fills completed_at' do
      sign_in nurse
      record = create(:daily_record, author: nurse)

      patch daily_record_path(record), params: { commit: 'complete', daily_record: { general_notes: 'Done' } }

      expect(record.reload).to be_completed
      expect(record.completed_at).to be_present
    end

    it 'preserves submitted values on an HTML error' do
      sign_in nurse
      record = create(:daily_record, author: nurse)

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Kept note', diaper_count: -2 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Kept note')
      expect(record.reload.diaper_count).to be_nil
    end

    it 'preserves submitted values on a Turbo Stream error' do
      sign_in nurse
      record = create(:daily_record, author: nurse)

      patch daily_record_path(record),
            params: { daily_record: { general_notes: 'Kept note', diaper_count: -2 } },
            headers: { 'Accept' => 'text/vnd.turbo-stream.html' }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq('text/vnd.turbo-stream.html')
      expect(response.body).to include('Kept note')
    end
  end

  describe 'PATCH /daily_records/:id/reopen' do
    it 'lets a manager reopen a completed record with a reason' do
      sign_in manager
      record = create(:daily_record, :completed)

      patch reopen_daily_record_path(record), params: { reopen_reason: 'Correção solicitada' }

      expect(response).to redirect_to(edit_daily_record_path(record))
      record.reload
      expect(record).to be_draft
      expect(record.completed_at).to be_nil
      expect(record.reopened_by).to eq(manager)
      expect(record.reopen_reason).to eq('Correção solicitada')
      expect(record.audits.last.comment).to eq('Correção solicitada')
    end

    it 'denies a nurse' do
      sign_in nurse
      record = create(:daily_record, :completed)

      patch reopen_daily_record_path(record), params: { reopen_reason: 'Correção' }

      expect(response).to redirect_to(root_path)
      expect(record.reload).to be_completed
    end

    it 'requires a reason' do
      sign_in manager
      record = create(:daily_record, :completed)

      patch reopen_daily_record_path(record)

      expect(response).to redirect_to(daily_record_path(record))
      expect(record.reload).to be_completed
      expect(record.reopened_at).to be_nil
    end

    it 'does not reopen a draft' do
      sign_in manager
      record = create(:daily_record)

      patch reopen_daily_record_path(record), params: { reopen_reason: 'Correção' }

      expect(response).to redirect_to(daily_record_path(record))
      expect(record.reload.reopened_at).to be_nil
    end
  end

  describe 'GET /daily_records' do
    it 'lists only active residents in the round' do
      sign_in nurse
      create(:resident, full_name: 'Ativa Ronda', status: :active)
      create(:resident, full_name: 'Arquivada Ronda', status: :archived)

      get daily_records_path

      expect(response.body).to include('Ativa Ronda')
      expect(response.body).not_to include('Arquivada Ronda')
    end

    it 'lists only the selected shift records' do
      sign_in nurse
      afternoon = create(:shift, name: 'Tarde', position: 1)
      morning_record = create(:daily_record, resident: resident, shift: shift, recorded_on: Date.current)
      afternoon_record = create(:daily_record, resident: resident, shift: afternoon, recorded_on: Date.current)

      get daily_records_path(shift_id: afternoon.id)

      expect(response.body).to include(edit_daily_record_path(afternoon_record))
      expect(response.body).not_to include(edit_daily_record_path(morning_record))
    end
  end

  it 'does not expose a destroy route' do
    expect { Rails.application.routes.recognize_path('/daily_records/1', method: :delete) }
      .to raise_error(ActionController::RoutingError)
  end
end
