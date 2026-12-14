require 'rails_helper'

RSpec.describe ConfirmationDialogsHelper, type: :helper do
  def render_dialog(title: 'Remover esta alergia?', message: 'Tem certeza?',
                    confirm_label: 'Remover', cancel_label: 'Cancelar',
                    trigger_class: 'btn btn-error', confirm_class: 'btn btn-error',
                    cancel_class: 'btn btn-soft btn-secondary',
                    method: :delete, url: '/residents/1/allergies/2')
    helper.render_confirmation_dialog(
      url: url, method: method, title: title, message: message,
      confirm_label: confirm_label, cancel_label: cancel_label,
      trigger_class: trigger_class, confirm_class: confirm_class,
      cancel_class: cancel_class
    ) { 'Remover' }
  end

  it 'renders a trigger button wired to the dialog via the flyonui overlay' do
    html = render_dialog

    expect(html).to have_css('button[data-overlay^="#confirm-"]')
    expect(html).to include('Remover')
  end

  it 'renders the modal with title, message, confirm and cancel buttons' do
    html = render_dialog

    expect(html).to have_css('div[role="dialog"].modal.hidden')
    expect(html).to have_css('h3.modal-title', text: 'Remover esta alergia?')
    expect(html).to have_css('.modal-body', text: 'Tem certeza?')
    expect(html).to have_css('button[type="submit"]', text: 'Remover')
    expect(html).to have_css('button:not([type="submit"])', text: 'Cancelar')
  end

  it 'uses a form action from the url and the delete method override' do
    html = render_dialog

    expect(html).to include('action="/residents/1/allergies/2"')
    expect(html).to have_css('input[name="_method"][value="delete"]', visible: false)
  end

  it 'renders the trigger without submitting the form' do
    html = render_dialog

    expect(html).to have_css('button[data-overlay][type="button"]')
  end

  it 'links trigger and cancel buttons to the same dialog id' do
    html = render_dialog

    trigger_id = html[/data-overlay="#([^"]+)"/, 1]
    expect(html.scan("data-overlay=\"##{trigger_id}\"").size).to be >= 2
  end

  it 'escapes title, message and labels' do
    html = render_dialog(title: '<script>x</script>', message: '<b>y</b>',
                         confirm_label: '<i>z</i>')

    expect(html).not_to include('<script>x</script>')
    expect(html).not_to include('<b>y</b>')
    expect(html).not_to include('<i>z</i>')
  end
end
