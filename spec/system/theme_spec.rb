require 'rails_helper'

RSpec.describe 'Theme', type: :feature, js: true do
  let(:user) { create(:user) }

  before do
    visit new_user_session_path
    page.execute_script("localStorage.setItem('theme', 'light')")
    visit new_user_session_path

    fill_in 'Email', with: user.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  after do
    page.execute_script("localStorage.removeItem('theme')")
  end

  it 'switches to the dark theme and remembers it' do
    expect(page).to have_css('html[data-theme="light"]', visible: :all)

    find('button[data-controller="theme"]').click

    expect(page).to have_css('html[data-theme="dark"]', visible: :all)
    expect(page.evaluate_script("localStorage.getItem('theme')")).to eq('dark')

    visit current_path

    expect(page).to have_css('html[data-theme="dark"]', visible: :all)
  end
end
