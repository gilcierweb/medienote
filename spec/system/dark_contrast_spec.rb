require 'rails_helper'

RSpec.describe 'Dark theme contrast', type: :feature, js: true do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident) }
  let(:pages) do
    [ dashboard_path, residents_path, resident_path(resident), daily_records_path,
      resident_medication_prescriptions_path(resident), resident_data_subject_requests_path(resident),
      audits_path, access_logs_path, incidents_path ]
  end

  before do
    create(:shift)
    create(:resident_allergy, resident: resident)
    create(:medication_prescription, resident: resident, prescribed_by: manager)
    create(:daily_record, :completed, resident: resident, author: manager)

    visit new_user_session_path
    page.execute_script("localStorage.setItem('theme', 'dark')")
    visit new_user_session_path

    fill_in 'Email', with: manager.email
    fill_in 'Senha', with: 'password123'
    click_button 'Entrar'
    expect(page).to have_css('#profile-dropdown')
  end

  after do
    page.execute_script("localStorage.removeItem('theme')") if page.current_url.include?('http')
  end

  it 'keeps every visible text at WCAG AA' do
    failures = {}

    pages.each do |path|
      visit path
      failures[path] = page.evaluate_script(<<~'JS')
        (() => {
          const canvas = document.createElement('canvas');
          canvas.width = canvas.height = 1;
          const ctx = canvas.getContext('2d');

          const toRgba = (color) => {
            ctx.globalCompositeOperation = 'copy';
            ctx.fillStyle = color;
            ctx.fillRect(0, 0, 1, 1);
            const [r, g, b, a] = ctx.getImageData(0, 0, 1, 1).data;
            return [r, g, b, a / 255];
          };

          const background = (element) => {
            const layers = [];
            for (let node = element; node; node = node.parentElement) {
              const [r, g, b, a] = toRgba(getComputedStyle(node).backgroundColor);
              if (a > 0) { layers.push([r, g, b, a]); if (a === 1) break; }
            }
            return layers.reverse().reduce((base, [r, g, b, a]) =>
              [r * a + base[0] * (1 - a), g * a + base[1] * (1 - a), b * a + base[2] * (1 - a)], [255, 255, 255]);
          };

          const luminance = ([r, g, b]) => {
            const channel = (v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); };
            return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b);
          };

          const ratio = (a, b) => {
            const [hi, lo] = luminance(a) > luminance(b)
              ? [luminance(a), luminance(b)] : [luminance(b), luminance(a)];
            return (hi + 0.05) / (lo + 0.05);
          };

          const found = [];
          document.querySelectorAll('body *').forEach((element) => {
            if (!element.offsetParent || element.closest('.sr-only, [hidden]')) return;
            const text = Array.from(element.childNodes)
              .filter((node) => node.nodeType === 3).map((node) => node.textContent.trim()).join(' ').trim();
            if (!text) return;

            const style = getComputedStyle(element);
            if (style.visibility === 'hidden' || style.display === 'none') return;

            const bg = background(element);
            const [r, g, b, a] = toRgba(style.color);
            const fg = [r * a + bg[0] * (1 - a), g * a + bg[1] * (1 - a), b * a + bg[2] * (1 - a)];
            const size = parseFloat(style.fontSize);
            const large = size >= 24 || (size >= 18.66 && parseInt(style.fontWeight, 10) >= 700);
            const value = ratio(fg, bg);

            if (value < (large ? 3 : 4.5)) {
              found.push({ text: text.slice(0, 40), ratio: Math.round(value * 100) / 100, size });
            }
          });
          return found;
        })()
      JS
    end

    expect(failures.values.flatten).to be_empty, -> { failures.reject { |_, found| found.empty? }.inspect }
  end
end
