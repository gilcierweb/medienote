require 'rails_helper'

RSpec.describe 'Reports::ResidentMonthly', type: :request do
  let(:nurse) { create(:user, :nurse) }
  let(:resident) { create(:resident, full_name: 'Maria Historico') }

  def report_path(month: '2026-11', **params)
    resident_monthly_report_path(resident_id: resident.public_uuid, month: month, **params)
  end

  it 'redirects anonymous visitors to sign in' do
    get report_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it 'shows only the resident records inside the requested month, ordered by date' do
    sign_in nurse
    first_day = create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 1), author: nurse)
    last_day = create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 30), author: nurse)
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 10, 31))
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 12, 1))
    create(:daily_record, recorded_on: Date.new(2026, 11, 15))

    get report_path

    expect(response).to have_http_status(:ok)
    expect(response.body).to include(resident.full_name)
    expect(response.body.index(I18n.l(first_day.recorded_on)))
      .to be < response.body.index(I18n.l(last_day.recorded_on))
  end

  it 'includes drafts identified as drafts' do
    sign_in nurse
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 5), status: :draft)

    get report_path

    expect(response.body).to include('Rascunho')
  end

  it 'renders incidents ordered by time' do
    sign_in nurse
    record = create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 5))
    create(:daily_record_incident, daily_record: record, occurred_at: Time.zone.parse('2026-11-05 14:00'), description: 'Segunda intercorrencia')
    create(:daily_record_incident, daily_record: record, occurred_at: Time.zone.parse('2026-11-05 08:00'), description: 'Primeira intercorrencia')

    get report_path

    expect(response.body.index('Primeira intercorrencia')).to be < response.body.index('Segunda intercorrencia')
  end

  it 'shows the medication administrations of the month only' do
    sign_in nurse
    prescription = create(:medication_prescription, resident: resident, name: 'Losartana')
    november = Time.zone.local(2026, 11, 5, 8, 0)
    december = Time.zone.local(2026, 12, 5, 8, 0)
    create(:medication_administration, medication_prescription: prescription, scheduled_at: november)
    create(:medication_administration, medication_prescription: prescription, scheduled_at: december)

    get report_path

    expect(response.body).to include('Losartana')
    expect(response.body).to include(I18n.l(november, format: :default))
    expect(response.body).not_to include(I18n.l(december, format: :default))
  end

  it 'uses the public uuid in the path and never the bigint id' do
    sign_in nurse

    expect(report_path).to include(resident.public_uuid)
    expect(report_path).not_to match(%r{/residents/#{resident.id}/})
  end

  it 'defaults to the current month for an invalid month parameter' do
    sign_in nurse
    create(:daily_record, resident: resident, recorded_on: Date.current, general_notes: 'Nota do mes atual')

    get resident_monthly_report_path(resident_id: resident.public_uuid, month: 'invalid')

    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Nota do mes atual')
  end

  it 'filters the records by status inside a turbo frame' do
    sign_in nurse
    create(:daily_record, :completed, resident: resident, recorded_on: Date.new(2026, 11, 2),
                           author: nurse, general_notes: 'Registro concluido')
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 3),
                           author: nurse, general_notes: 'Registro rascunho')

    get report_path(status: 'completed')

    expect(response.body).to include('Registro concluido')
    expect(response.body).not_to include('Registro rascunho')
    expect(response.body).to include('turbo-frame id="monthly_records"')
    expect(response.body).to include('data-turbo-frame="monthly_records"')
  end

  it 'filters the records by author' do
    sign_in nurse
    other_nurse = create(:user, :nurse)
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 2),
                         author: nurse, general_notes: 'Feito por Dalila')
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 3),
                         author: other_nurse, general_notes: 'Feito por Marina')

    get report_path(author_id: nurse.id)

    expect(response.body).to include('Feito por Dalila')
    expect(response.body).not_to include('Feito por Marina')
  end

  it 'filters the records by notes content' do
    sign_in nurse
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 2),
                         general_notes: 'Paciente com febre alta')
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 3),
                         general_notes: 'Paciente tranquilo')

    get report_path(q: 'febre')

    expect(response.body).to include('Paciente com febre alta')
    expect(response.body).not_to include('Paciente tranquilo')
  end

  it 'filters the records by shift' do
    sign_in nurse
    morning = create(:shift, name: 'Manhã', position: 0)
    afternoon = create(:shift, name: 'Tarde', position: 1)
    create(:daily_record, resident: resident, shift: morning, recorded_on: Date.new(2026, 11, 2),
                         general_notes: 'Registro da manhã')
    create(:daily_record, resident: resident, shift: afternoon, recorded_on: Date.new(2026, 11, 3),
                         general_notes: 'Registro da tarde')

    get report_path(shift_id: afternoon.id)

    expect(response.body).to include('Registro da tarde')
    expect(response.body).not_to include('Registro da manhã')
  end

  it 'shows the addenda of the records' do
    sign_in nurse
    record = create(:daily_record, :completed, resident: resident, recorded_on: Date.new(2026, 11, 5), author: nurse)
    create(:daily_record_addendum, daily_record: record, content: 'Correção posterior')

    get report_path

    expect(response.body).to include('Correção posterior')
  end
end
