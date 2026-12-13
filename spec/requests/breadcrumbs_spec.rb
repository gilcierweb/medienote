require 'rails_helper'

RSpec.describe 'Breadcrumbs', type: :request do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident, full_name: 'Maria Trilha') }

  before { sign_in manager }

  def breadcrumb_texts
    Nokogiri::HTML(response.body).css('nav.breadcrumbs li').map { |item| item.text.strip }.reject(&:empty?)
  end

  def breadcrumb_separators
    Nokogiri::HTML(response.body).css('nav.breadcrumbs li.breadcrumbs-separator')
  end

  it 'renders the trail up to the resident' do
    get resident_path(resident)

    expect(breadcrumb_texts).to eq([ 'Painel', 'Residentes', 'Maria Trilha' ])
    expect(breadcrumb_separators.size).to eq(2)
    expect(breadcrumb_separators.first.css('span.icon-\\[tabler--chevron-right\\]')).to be_present
  end

  it 'marks the last crumb as the current page' do
    get resident_path(resident)

    current = Nokogiri::HTML(response.body).css('nav.breadcrumbs li[aria-current="page"]')
    expect(current.map { |item| item.text.strip }).to eq([ 'Maria Trilha' ])
  end

  it 'renders a single crumb on the dashboard' do
    get dashboard_path

    expect(breadcrumb_texts).to eq([ 'Painel' ])
    expect(breadcrumb_separators).to be_empty
  end

  it 'renders the medication trail' do
    prescription = create(:medication_prescription, resident: resident)
    get resident_medication_prescription_path(resident, prescription)

    expect(breadcrumb_texts).to eq([ 'Painel', 'Residentes', 'Maria Trilha', 'Medicações', 'Losartana' ])
  end

  it 'renders the privacy trail' do
    get resident_data_subject_requests_path(resident)

    expect(breadcrumb_texts).to eq([ 'Painel', 'Residentes', 'Maria Trilha', 'Privacidade' ])
  end
end
