require 'rails_helper'

RSpec.describe 'Daily round', type: :system do
  let(:nurse) { create(:user, :nurse) }

  before do
    driven_by(:rack_test)
    login_as(nurse, scope: :user)
  end

  let!(:shift) { create(:shift, name: 'Manhã', position: 0) }

  it 'saves a resident and advances to the next active one' do
    first = create(:resident, full_name: 'Ana Primeira')
    create(:resident, full_name: 'Bia Segunda')
    create(:resident, full_name: 'Carla Inativa', status: :inactive)

    visit daily_records_path
    within('li', text: 'Ana Primeira') { click_link 'Iniciar' }

    select 'Bom', from: 'Apetite'
    fill_in 'Fraldas', with: '3'
    fill_in 'Anotações gerais', with: 'Sem intercorrências'
    click_button 'Salvar e avançar'

    expect(page).to have_content('Bia Segunda')
    expect(DailyRecord.find_by(resident: first, recorded_on: Date.current).diaper_count).to eq(3)
  end

  it 'finishes the round on the last active resident' do
    create(:resident, full_name: 'Zelia Ultima')

    visit daily_records_path
    within('li', text: 'Zelia Ultima') { click_link 'Iniciar' }
    click_button 'Salvar e avançar'

    expect(page).to have_content('Ronda concluída.')
  end
end
