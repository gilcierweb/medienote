require 'rails_helper'

RSpec.describe 'Toast notifications', type: :feature, js: true do
  def submit_invalid_sign_in
    visit new_user_session_path
    fill_in 'Email', with: 'missing@example.com'
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'

    expect(page).to have_css('[data-controller="toast"] [data-toast-target="toast"][role="alert"]', text: /inválid/i)
    # The inline flash (layouts/partials/_flash) coexists with the toast.
    expect(page).to have_css('div[role="alert"].alert.my-4', text: /inválid/i)
  end

  it 'shows a failed sign-in as a dismissible toast' do
    submit_invalid_sign_in

    find('button[aria-label="Fechar"]').click

    expect(page).not_to have_css('[data-toast-target="toast"]')
  end

  it 'auto-dismisses the toast after the timeout, with the timeline in sync' do
    submit_invalid_sign_in

    expect(page).to have_css('[data-toast-target="progress"]')
    duration = evaluate_script(%q{getComputedStyle(document.querySelector('[data-toast-target="progress"]')).animationDuration})
    expect(duration).to eq('4s')

    expect(page).not_to have_css('[data-toast-target="toast"]')
  end
end
