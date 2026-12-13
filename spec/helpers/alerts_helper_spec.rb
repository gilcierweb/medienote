require 'rails_helper'

RSpec.describe AlertsHelper, type: :helper do
  describe '#render_alert' do
    it 'renders an alert with role="alert", variant classes, default icon and title' do
      html = helper.render_alert(variant: 'warning', title: 'Atenção')

      expect(html).to have_css('div[role="alert"]')
      expect(html).to have_css('div.alert.alert-warning')
      expect(html).to include('icon-[tabler--alert-triangle]')
      expect(html).to include('Atenção')
    end

    it 'renders a body paragraph' do
      html = helper.render_alert(variant: 'error', body: 'Falha na exportação')

      expect(html).to have_css('div.alert.alert-error')
      expect(html).to include('Falha na exportação')
    end

    it 'renders list items' do
      html = helper.render_alert(variant: 'warning', list: [ 'Penicilina', 'Ácido acetilsalicílico' ])

      expect(html).to have_css('ul li', text: 'Penicilina')
      expect(html).to have_css('ul li', text: 'Ácido acetilsalicílico')
    end

    it 'allows overriding the icon' do
      html = helper.render_alert(variant: 'warning', icon: 'icon-[tabler--ban]', body: 'X')

      expect(html).to include('icon-[tabler--ban]')
      expect(html).not_to include('icon-[tabler--alert-triangle]')
    end

    it 'adds extra classes' do
      html = helper.render_alert(variant: 'success', body: 'OK', extra_class: 'mb-6')

      expect(html).to have_css('div[role="alert"].mb-6')
    end

    it 'escapes title, body and list items' do
      html = helper.render_alert(variant: 'info', title: '<b>perigoso</b>', body: '<script>x</script>', list: [ '<script>y</script>' ])

      expect(html).to include('&lt;b&gt;perigoso&lt;/b&gt;')
      expect(html).to include('&lt;script&gt;x&lt;/script&gt;')
      expect(html).to include('&lt;script&gt;y&lt;/script&gt;')
    end

    it 'raises for an unknown variant' do
      expect { helper.alert_variant('neuteal') }.to raise_error(ArgumentError, /neuteal/)
    end
  end
end
