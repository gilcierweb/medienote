require 'rails_helper'

RSpec.describe 'Dashboard', type: :request do
  it 'redirects anonymous visitors to sign in' do
    get dashboard_path

    expect(response).to redirect_to(new_user_session_path)
  end

  it 'renders for authenticated users' do
    sign_in create(:user)

    get dashboard_path

    expect(response).to have_http_status(:ok)
  end

  it 'offers the theme toggle' do
    sign_in create(:user)

    get dashboard_path

    expect(response.body).to include('data-controller="theme"')
  end

  it 'sets a page-specific title' do
    sign_in create(:user)

    get dashboard_path

    expect(response.body).to include('<title>Painel · MedieNote</title>')
  end

  it 'links the incident stat to the incident list' do
    sign_in create(:user)

    get dashboard_path

    expect(response.body).to include(incidents_path)
  end

  it 'summarizes the rounds of active residents' do
    user = create(:user)
    sign_in user
    resident = create(:resident, full_name: 'Maria Synthetic')
    create(:daily_record, :completed, resident: resident, author: user)

    get dashboard_path

    expect(response.body).to include('Maria Synthetic')
    expect(response.body).to include('1/1')
    expect(response.body).to include('Todas as rondas de hoje foram registradas.')
  end

  it 'lists residents without a record today' do
    sign_in create(:user)
    create(:resident, full_name: 'João Synthetic')

    get dashboard_path

    expect(response.body).to include('João Synthetic')
    expect(response.body.include?('Todas as rondas de hoje foram registradas.')).to be(false)
  end

  it 'lists recent incidents with severity and resident' do
    user = create(:user)
    sign_in user
    record = create(:daily_record, resident: create(:resident, full_name: 'Ana Synthetic'), author: user)
    create(:daily_record_incident, daily_record: record, severity: :high, description: 'Queda no corredor')

    get dashboard_path

    expect(response.body).to include('Queda no corredor')
    expect(response.body).to include('Ana Synthetic')
  end

  it 'counts only the rounds of the current shift' do
    user = create(:user)
    sign_in user
    resident = create(:resident)
    morning = create(:shift, name: 'Manhã', position: 0)
    afternoon = create(:shift, name: 'Tarde', position: 1)
    create(:daily_record, :completed, resident: resident, author: user, shift: morning)
    create(:daily_record, :completed, resident: resident, author: user, shift: afternoon)

    get dashboard_path

    expect(response.body).to include('1/1')
  end

  describe 'data subject request alerts' do
    before { allow(DataSubjectRequest).to receive(:deadline_days).and_return(15) }

    it 'alerts managers about overdue requests' do
      sign_in create(:user, :manager)
      create(:data_subject_request, resident: create(:resident, full_name: 'Maria Synthetic'), received_at: 20.days.ago)

      get dashboard_path

      expect(response.body).to include('Pedido de titular vencido')
      expect(response.body).to include('Maria Synthetic')
    end

    it 'does not alert caregivers' do
      sign_in create(:user, :caregiver)
      create(:data_subject_request, received_at: 20.days.ago)

      get dashboard_path

      expect(response.body).not_to include('Pedido de titular')
    end

    it 'does not alert while the deadline is not configured' do
      allow(DataSubjectRequest).to receive(:deadline_days).and_return(nil)
      sign_in create(:user, :manager)
      create(:data_subject_request, received_at: 20.days.ago)

      get dashboard_path

      expect(response.body).not_to include('Pedido de titular')
    end
  end
end
