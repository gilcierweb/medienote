require 'rails_helper'

RSpec.describe 'Audits', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager) }
  let(:nurse) { create(:user, :nurse) }

  describe 'GET /audits' do
    it 'allows admin' do
      sign_in admin

      get audits_path

      expect(response).to have_http_status(:ok)
    end

    it 'allows manager' do
      sign_in manager

      get audits_path

      expect(response).to have_http_status(:ok)
    end

    it 'denies nurse' do
      sign_in nurse

      get audits_path

      expect(response).to redirect_to(root_path)
    end

    it 'filters by resource type' do
      sign_in admin
      resident = create(:resident)
      resident.update!(room_number: '42')
      profile = create(:profile)
      profile.update!(phone: '123456')

      get audits_path, params: { resource: 'Resident' }

      rows = Nokogiri::HTML(response.body).css('table tbody tr').map(&:text)
      expect(rows).to be_present
      expect(rows).to all(include('Resident'))
    end
  end

  describe 'GET /audits/:id' do
    it 'shows previous values to admin' do
      sign_in admin
      resident = create(:resident, room_number: '101')
      resident.update!(room_number: '202')

      get audit_path(resident.audits.last)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('101')
      expect(response.body).to include('202')
    end

    it 'denies caregiver' do
      sign_in create(:user, :caregiver)
      resident = create(:resident)
      resident.update!(room_number: '202')

      get audit_path(resident.audits.last)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'changes to completed daily records' do
    let(:record) { create(:daily_record, :completed, author: nurse, general_notes: 'Original') }

    it 'refuses a manager change without a comment' do
      sign_in manager

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Sem justificativa' } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(record.reload.general_notes).to eq('Original')
    end

    it 'accepts a manager change with a comment and stores user, comment and previous values' do
      sign_in manager

      patch daily_record_path(record),
            params: { daily_record: { general_notes: 'Com justificativa', audit_comment: 'Correção solicitada' } }

      expect(response).to redirect_to(daily_record_path(record))
      audit = record.audits.last
      expect(audit.user).to eq(manager)
      expect(audit.comment).to eq('Correção solicitada')
      expect(audit.audited_changes['general_notes']).to eq(%w[Original Com\ justificativa])
    end

    it 'denies a nurse and does not mutate' do
      sign_in nurse

      patch daily_record_path(record), params: { daily_record: { general_notes: 'Intruso', audit_comment: 'x' } }

      expect(response).to redirect_to(root_path)
      expect(record.reload.general_notes).to eq('Original')
    end
  end

  describe 'auditing of residents and profiles' do
    it 'records the authenticated user on resident changes' do
      sign_in manager
      resident = create(:resident)

      patch resident_path(resident), params: { resident: { room_number: '303' } }

      expect(resident.audits.last.user).to eq(manager)
    end

    it 'records the authenticated user on profile changes' do
      sign_in admin
      profile = create(:profile)

      patch admin_user_path(profile.user),
            params: { user: { role: 'nurse', profile_attributes: { phone: '11911112222' } } }

      expect(profile.audits.last.user).to eq(admin)
    end
  end

  it 'does not expose edit or destroy routes for audits' do
    expect { Rails.application.routes.recognize_path('/audits/1/edit') }
      .to raise_error(ActionController::RoutingError)
    expect { Rails.application.routes.recognize_path('/audits/1', method: :delete) }
      .to raise_error(ActionController::RoutingError)
  end
end
