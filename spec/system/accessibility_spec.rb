require 'rails_helper'

RSpec.describe 'Accessibility', type: :system do
  before { driven_by(:rack_test) }

  it 'marks the document language' do
    visit root_path

    expect(page).to have_css('html[lang="pt-BR"]')
  end

  it 'provides a skip link and labels every field on the sign in page' do
    visit new_user_session_path

    expect(page).to have_css('a[href="#main-content"]', visible: :all)
    expect(page).to have_field('Email')
    expect(page).to have_field('Senha')
    expect(page).to have_button('Entrar')

    page.all('input:not([type=hidden]):not([type=submit])').each do |input|
      expect(input[:id]).to be_present
      expect(page).to have_css("label[for='#{input[:id]}']")
    end
  end

  it 'labels every field and identifies the resident during the round' do
    login_as create(:user, :nurse), scope: :user
    resident = create(:resident, full_name: 'Acessível Synthetic')

    visit new_daily_record_path(resident: resident.public_uuid)

    expect(page).to have_content('Acessível Synthetic')

    page.all('input:not([type=hidden]), select, textarea').each do |field|
      next if field[:id].blank?

      expect(page).to have_css("label[for='#{field[:id]}']")
    end
  end

  it 'announces validation errors' do
    login_as create(:user, :nurse), scope: :user
    resident = create(:resident)

    visit new_daily_record_path(resident: resident.public_uuid)
    fill_in 'Fraldas', with: '-1'
    click_button 'Salvar'

    expect(page).to have_css('[role="alert"]')
  end
end
