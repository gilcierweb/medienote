require 'rails_helper'

RSpec.describe 'Audit consultation', type: :system do
  let(:manager) { create(:user, :manager) }

  before do
    driven_by(:rack_test)
    login_as(manager, scope: :user)
  end

  it 'shows a resident change in the audit list' do
    resident = create(:resident, full_name: 'Auditada Synthetic')

    visit edit_resident_path(resident)
    fill_in 'Quarto', with: '909'
    click_button 'Salvar'
    visit audits_path

    expect(page).to have_content('Resident')
    expect(page).to have_content(manager.email)
  end
end
