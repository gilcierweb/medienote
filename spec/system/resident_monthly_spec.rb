require 'rails_helper'

RSpec.describe 'Monthly resident history', type: :system do
  let(:nurse) { create(:user, :nurse) }
  let(:resident) { create(:resident, full_name: 'Maria Historico') }

  before do
    driven_by(:rack_test)
    login_as(nurse, scope: :user)
  end

  it 'shows the resident records of the month' do
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 11, 10), general_notes: 'Nota do historico')

    visit resident_monthly_report_path(resident_id: resident.public_uuid, month: '2026-11')

    expect(page).to have_content('Maria Historico')
    expect(page).to have_content('Nota do historico')
  end

  it 'does not show records from another month' do
    create(:daily_record, resident: resident, recorded_on: Date.new(2026, 10, 10), general_notes: 'Nota de outubro')

    visit resident_monthly_report_path(resident_id: resident.public_uuid, month: '2026-11')

    expect(page).not_to have_content('Nota de outubro')
  end
end
