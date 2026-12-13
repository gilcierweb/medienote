require 'rails_helper'

RSpec.describe 'Visual check', type: :feature, js: true do
  let!(:manager) do
    user = create(:user, :manager, email: 'gestora@medienote.test')
    create(:profile, user: user, full_name: 'Marina Gestora', phone: '(11) 99999-0000')
    user
  end
  let!(:ana) { create(:resident, full_name: 'Ana Primeira', room_number: '101') }
  let!(:bia) { create(:resident, full_name: 'Bia Segunda', room_number: '102') }
  let!(:carla) { create(:resident, full_name: 'Carla Terceira', room_number: '103') }
  let!(:record) do
    create(:daily_record, resident: ana, author: manager, recorded_on: Date.current,
                          general_notes: 'Sem intercorrências hoje.', diaper_count: 3)
  end
  let!(:incident) do
    create(:daily_record_incident, daily_record: record, severity: :medium,
                                   description: 'Queda sem lesão', occurred_at: Time.current)
  end
  let!(:export) do
    create(:report_export, resident: ana, requested_by: manager,
                           month: Date.current.beginning_of_month, status: :processing)
  end

  def shot(name)
    page.save_screenshot("/tmp/opencode/#{name}.png", full: true)
  end

  def mobile
    page.driver.browser.manage.window.resize_to(390, 844)
  end

  def desktop
    page.driver.browser.manage.window.resize_to(1440, 900)
  end

  before do
    desktop
    visit new_user_session_path
    fill_in 'Email', with: manager.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  it 'captures the admin pages' do
    visit dashboard_path
    shot('dashboard')

    visit daily_records_path
    shot('round')

    visit daily_record_path(record)
    shot('record_show')

    visit new_daily_record_path(resident: bia.public_uuid)
    shot('record_new')

    visit edit_daily_record_path(record)
    shot('record_edit')

    visit new_resident_path
    shot('resident_new')

    visit edit_resident_path(ana)
    shot('resident_edit')

    visit audits_path
    shot('audits')

    visit audit_path(Audited::Audit.last)
    shot('audit_show')

    visit admin_users_path
    shot('users')

    visit admin_user_path(manager)
    shot('user_show')

    visit new_admin_user_path
    shot('user_new')

    visit devices_path
    shot('devices')

    visit resident_monthly_report_path(resident_id: ana.public_uuid, month: Date.current.strftime('%Y-%m'))
    shot('monthly')

    visit report_export_path(export)
    shot('export')

    mobile
    visit daily_records_path
    shot('round_mobile')

    visit new_daily_record_path(resident: bia.public_uuid)
    shot('record_new_mobile')

    visit audits_path
    shot('audits_mobile')

    visit dashboard_path
    shot('dashboard_mobile')
  end
end
