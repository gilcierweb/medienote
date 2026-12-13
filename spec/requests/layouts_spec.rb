require 'rails_helper'

RSpec.describe 'Layouts', type: :request do
  it 'renders the public landing page without the authenticated shell' do
    get root_path

    expect(response.body).not_to include('id="layout-sidebar"')
    expect(response.body).to include(I18n.t('navigation.sign_in'))
  end

  it 'renders the sign in page in the auth layout' do
    get new_user_session_path

    expect(response.body).to include('id="auth-card"')
    expect(response.body).not_to include('id="layout-sidebar"')
  end

  describe 'authenticated pages' do
    it 'renders the shell with the shared navigation' do
      sign_in create(:user, :caregiver)

      get dashboard_path

      expect(response.body).to include('id="layout-sidebar"')
      expect(response.body).to include(I18n.t('navigation.round'))
      expect(response.body).to include(I18n.t('navigation.residents'))
      expect(response.body).to include(I18n.t('navigation.devices'))
    end

    it 'hides administration links from a caregiver' do
      sign_in create(:user, :caregiver)

      get dashboard_path

      expect(response.body).not_to include(I18n.t('navigation.audits'))
      expect(response.body).not_to include(I18n.t('navigation.accounts'))
    end

    it 'shows audits but not accounts to a manager' do
      sign_in create(:user, :manager)

      get dashboard_path

      expect(response.body).to include(I18n.t('navigation.audits'))
      expect(response.body).not_to include(I18n.t('navigation.accounts'))
    end

    it 'shows audits and accounts to an admin' do
      sign_in create(:user, :admin)

      get dashboard_path

      expect(response.body).to include(I18n.t('navigation.audits'))
      expect(response.body).to include(I18n.t('navigation.accounts'))
    end

    it 'keeps the sign out wired to the offline queue' do
      sign_in create(:user, :caregiver)

      get dashboard_path

      expect(response.body).to include('offline-queue#logout')
    end
  end
end
