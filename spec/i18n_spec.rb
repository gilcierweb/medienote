require 'rails_helper'

RSpec.describe 'I18n', type: :request do
  it 'uses pt-BR as the default and current locale' do
    expect(I18n.default_locale).to eq(:"pt-BR")
    expect(I18n.locale).to eq(:"pt-BR")
  end

  it 'loads locale files organized by domain' do
    expect(I18n.load_path).to include(a_string_ending_with('defaults/pt-BR.yml'))
    expect(I18n.load_path).to include(a_string_ending_with('models/daily_record/pt-BR.yml'))
    expect(I18n.load_path).to include(a_string_ending_with('views/residents/pt-BR.yml'))
  end

  it 'renders the sign in page in pt-BR' do
    get new_user_session_path

    expect(response.body).to include('Entrar')
    expect(response.body).not_to include('Log in')
    expect(response.body).not_to include('translation missing')
  end

  describe 'authenticated flows rendered in pt-BR' do
    let(:user) { create(:user, :manager) }
    let(:resident) { create(:resident) }

    before { sign_in user }

    it 'residents list' do
      get residents_path

      expect(response.body).to include('Residentes')
      expect(response.body).not_to include('translation missing')
    end

    it 'daily round' do
      get daily_records_path

      expect(response.body).to include('Ronda do dia')
      expect(response.body).not_to include('translation missing')
    end

    it 'monthly history' do
      get resident_monthly_report_path(resident_id: resident.public_uuid, month: Date.current.strftime('%Y-%m'))

      expect(response.body).to include('Histórico mensal')
      expect(response.body).not_to include('translation missing')
    end

    it 'audit consultation' do
      get audits_path

      expect(response.body).to include('Auditoria')
      expect(response.body).not_to include('translation missing')
    end

    it 'validation errors' do
      post residents_path, params: { resident: { full_name: '' } }

      expect(response.body).to include('Nome completo')
      expect(response.body).to include('não pode ficar em branco')
      expect(response.body).not_to include("can't be blank")
      expect(response.body).not_to include('translation missing')
    end
  end
end
