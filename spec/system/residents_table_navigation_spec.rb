require 'rails_helper'

RSpec.describe 'Residents table navigation', type: :feature, js: true do
  let(:manager) { create(:user, :manager) }

  before do
    visit new_user_session_path
    fill_in 'Email', with: manager.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  it 'filters inside the results frame' do
    create(:resident, full_name: 'Filtrada Synthetic')
    create(:resident, full_name: 'Outra Synthetic')

    visit residents_path
    page.execute_script('window.__frameMarker = true')
    fill_in 'q', with: 'Filtrada'
    click_button 'Filtrar'

    expect(page).to have_content('Filtrada Synthetic')
    expect(page).not_to have_content('Outra Synthetic')
    expect(page.evaluate_script('window.__frameMarker')).to be(true)
  end

  it 'paginates inside the results frame' do
    create_list(:resident, 11)

    visit residents_path
    page.execute_script('window.__frameMarker = true')
    within('nav.pagy') { click_link '2' }

    expect(page).to have_content('Exibindo 11-11 de 11 residentes')
    expect(page.evaluate_script('window.__frameMarker')).to be(true)
  end
end
