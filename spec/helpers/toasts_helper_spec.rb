require 'rails_helper'

RSpec.describe ToastsHelper, type: :helper do
  describe '#render_toast' do
    it 'renders a toast with role="alert", variant classes, icon and message' do
      html = helper.render_toast('notice', 'Apresentação criada')

      expect(html).to have_css('div[role="alert"]')
      expect(html).to have_css('div.alert.alert-success')
      expect(html).to include('icon-[tabler--circle-check]')
      expect(html).to include('Apresentação criada')
    end

    it 'maps alert to an error toast' do
      html = helper.render_toast('alert', 'Algo deu errado')

      expect(html).to have_css('div.alert.alert-error')
      expect(html).to include('icon-[tabler--circle-x]')
      expect(html).to include('Algo deu errado')
    end

    it 'lays out icon, message and close button in a row with a progress timeline' do
      html = helper.render_toast('notice', 'OK')

      expect(html).to have_css('div[role="alert"].flex.items-center.gap-4.relative.overflow-hidden')
      expect(html).to have_css('[data-toast-target="progress"][aria-hidden="true"]')
    end

    it 'renders a close button wired to the toast controller' do
      html = helper.render_toast('notice', 'OK')

      expect(html).to have_css('button[data-action="toast#dismiss"]')
      expect(html).to include('aria-label')
    end

    it 'escapes the message' do
      html = helper.render_toast('alert', '<script>x</script>')

      expect(html).to include('&lt;script&gt;')
      expect(html).not_to include('<script>x</script>')
    end

    it 'raises for an unknown type' do
      expect { helper.toast_variant('neuteal') }.to raise_error(ArgumentError, /neuteal/)
    end
  end

  describe 'layouts/partials/_toasts' do
    it 'renders only string messages for known types, skipping Devise flags like timedout' do
      allow(helper).to receive(:flash).and_return({ 'timedout' => true, 'alert' => 'Sua sessão expirou' })

      html = helper.render(partial: 'layouts/partials/toasts')

      expect(html).to have_css('[data-toast-target="toast"]', text: 'Sua sessão expirou')
      expect(html).not_to have_css('[data-toast-target="toast"]', text: 'true')
    end

    it 'renders nothing when there are no renderable messages' do
      allow(helper).to receive(:flash).and_return({ 'timedout' => true })

      html = helper.render(partial: 'layouts/partials/toasts')

      expect(html).to be_blank
    end
  end

  describe 'layouts/partials/_flash' do
    it 'renders string messages and skips Devise flags like timedout' do
      allow(helper).to receive(:flash).and_return({ 'timedout' => true, 'alert' => 'Sua sessão expirou' })

      html = helper.render(partial: 'layouts/partials/flash')

      expect(html).to have_css('div[role="alert"].alert.alert-error.my-4', text: 'Sua sessão expirou')
      expect(html).not_to match(/>\s*true\s*</)
    end
  end
end
