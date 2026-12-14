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

  it 'filters by user, resource type and date range' do
    sign_in manager
    other = create(:user, :manager)
    resident = create(:resident)
    create(:access_log, user: manager, resource: resident, created_at: 2.days.ago)
    create(:access_log, user: other, resource: resident, created_at: 2.days.ago)
    create(:access_log, user: manager, resource: create(:daily_record), created_at: 10.days.ago)

    get access_logs_path, params: { user_id: manager.id, resource_type: 'Resident',
                                    from: 3.days.ago.to_date, to: Date.current }

    expect(Nokogiri::HTML(response.body).css('tbody tr').size).to eq(1)
  end

  it 'shows the resident name and link instead of the raw id' do
    sign_in manager
    resident = create(:resident, full_name: 'Maria Acesso')
    create(:access_log, user: manager, resource: resident)

    get access_logs_path

    expect(response.body).to include('Maria Acesso')
    expect(response.body).to include(resident_path(resident))
  end

  it 'exports the filtered accesses as CSV' do
    sign_in manager
    create(:access_log, user: manager, resource: create(:resident))

    get access_logs_path(format: :csv)

    expect(response.media_type).to eq('text/csv')
    expect(response.body).to include('data,usuario,recurso,acao,ip')
  end
end
