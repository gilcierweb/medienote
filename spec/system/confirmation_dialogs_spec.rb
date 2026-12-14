require 'rails_helper'

RSpec.describe 'Confirmation dialogs', type: :system, js: true do
  let(:manager) { create(:user, :manager) }
  let!(:resident) { create(:resident, full_name: 'Residente Synthetic') }
  let!(:allergy) { create(:resident_allergy, resident: resident, substance: 'Penicilina') }

  before do
    login_as(manager, scope: :user)
  end

  it 'opens the dialog, cancels, and submits through the dialog' do
    visit resident_medication_prescriptions_path(resident)

    trigger = find('button[data-overlay^="#confirm-"]')
    expect(page).to have_no_css('div[role="dialog"]', visible: :visible)
    trigger.click

    dialog = find('div[role="dialog"]', visible: :visible)
    expect(dialog).to have_text('Remover alergia')
    expect(dialog).to have_text('Remover esta alergia?')

    click_button 'Cancelar'
    expect(page).to have_no_css('div[role="dialog"]', visible: :visible)

    trigger.click
    find('div[role="dialog"] button[type="submit"]', visible: :visible).click

    expect(page).to have_no_css('div[role="dialog"]', visible: :visible)
    expect(page).to have_no_text('Penicilina')
    expect(resident.reload.allergies.reload).to be_empty
  end
end
