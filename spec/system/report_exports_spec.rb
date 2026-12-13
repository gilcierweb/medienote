require 'rails_helper'

RSpec.describe 'Report exports', type: :feature, js: true do
  include ActiveJob::TestHelper

  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident, full_name: 'Exportada System') }

  before do
    create(:daily_record, :completed, resident: resident, recorded_on: Date.new(2026, 11, 5), general_notes: 'Registro exportado')

    visit new_user_session_path
    fill_in 'Email', with: manager.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  it 'requests the PDF, polls the state and offers the authorized download' do
    allow(FerrumPdf).to receive(:render_pdf).and_return('%PDF system')

    visit resident_monthly_report_path(resident_id: resident.public_uuid, month: '2026-11')
    click_button 'Exportar PDF'

    expect(page).to have_content('Preparando exportação')

    perform_enqueued_jobs

    expect(page).to have_link('Baixar PDF', href: report_export_path(ReportExport.last, format: :pdf))
    expect(page).to have_no_content('Preparando exportação')
  end

  it 'retries a failed export outside the frame' do
    report_export = create(:report_export, resident: resident, month: Date.new(2026, 11, 1), status: :failed,
                                           error_code: 'chrome_unavailable')
    visit report_export_path(report_export)

    expect(page).to have_content('Exportação indisponível no momento')
    click_button 'Tentar novamente'

    expect(page).to have_content('Preparando exportação')
    expect(page).to have_content(ReportExport.last.resident.full_name)
  end
end
