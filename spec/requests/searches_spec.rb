require 'rails_helper'

RSpec.describe 'Searches', type: :request do
  let(:user) { create(:user, :nurse) }

  it 'finds residents, prescriptions and records by the query' do
    resident = create(:resident, full_name: 'Buscável Silva')
    create(:medication_prescription, resident: resident, name: 'Buscável Med')
    record = create(:daily_record, resident: resident, general_notes: 'nota buscável')
    sign_in user

    get search_path, params: { q: 'Buscável' }

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Buscável Silva')
    expect(response.body).to include('Buscável Med')
    expect(response.body).to include(daily_record_path(record))
  end

  it 'does not load the shift with one query per record' do
    create_list(:daily_record, 3, general_notes: 'ronda contável')
    sign_in user

    shift_queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      next if payload[:cached]

      shift_queries << payload[:sql] if payload[:sql].include?('FROM "shifts"')
    end
    ActiveSupport::Notifications.subscribed(subscriber, 'sql.active_record') do
      get search_path, params: { q: 'contável' }
    end

    # Eager loading joins or preloads the shift; it never queries it per record.
    expect(shift_queries.size).to be <= 1
  end

  it 'finds a record by its own text' do
    record = create(:daily_record, general_notes: 'texto exclusivo')
    sign_in user

    get search_path, params: { q: 'exclusivo' }

    expect(response.body).to include(daily_record_path(record))
  end

  it 'ignores accents in names and record text' do
    resident = create(:resident, full_name: 'José Buscável')
    record = create(:daily_record, resident: resident, general_notes: 'pressão alta')
    sign_in user

    get search_path, params: { q: 'Jose' }
    expect(response.body).to include('José Buscável')

    get search_path, params: { q: 'pressao' }
    expect(response.body).to include(daily_record_path(record))
  end

  it 'shows the hint without a query' do
    sign_in user

    get search_path

    expect(response.body).to include('Busque por residente')
    expect(response.body).not_to include('Resultados para')
  end

  it 'redirects a family user to the family area' do
    sign_in create(:user, :family)

    get search_path, params: { q: 'x' }

    expect(response).to redirect_to(family_residents_path)
  end
end
