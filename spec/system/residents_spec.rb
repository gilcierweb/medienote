require 'rails_helper'

RSpec.describe 'Resident management', type: :system do
  let(:manager) { create(:user, :manager) }

  before do
    driven_by(:rack_test)
    login_as(manager, scope: :user)
  end

  it 'creates a resident and sees it in the list' do
    visit residents_path
    click_link 'Novo residente'

    fill_in 'Nome completo', with: 'Joana Synthetic'
    fill_in 'Data de nascimento', with: '1940-05-10'
    fill_in 'Quarto', with: '12'
    click_button 'Salvar'

    expect(page).to have_content('Joana Synthetic')
  end

  it 'filters the list by name' do
    create(:resident, full_name: 'Buscada Synthetic')
    create(:resident, full_name: 'Outra Pessoa')

    visit residents_path
    fill_in 'Buscar por nome', with: 'Buscada'
    click_button 'Filtrar'

    expect(page).to have_content('Buscada Synthetic')
    expect(page).not_to have_content('Outra Pessoa')
  end
end
