require 'rails_helper'

RSpec.describe MonthlyReportPdfJob do
  include ActiveJob::TestHelper

  let(:resident) { create(:resident, full_name: 'Maria Exportada') }
  let(:author) { create(:user, :nurse) }
  let(:month) { Date.new(2026, 11, 1) }
  let(:report_export) { create(:report_export, resident: resident, month: month) }
  let(:pdf) { '%PDF-1.4 renderizado' }
  let(:rendered_html) { [] }

  before do
    create(:daily_record, :completed, resident: resident, author: author, recorded_on: month + 4.days,
                          mood_status: :calm, general_notes: 'Dormiu bem')
    create(:daily_record, resident: resident, author: author, recorded_on: month + 5.days,
                          status: :draft, general_notes: 'Rascunho do mes')
    create(:daily_record, resident: resident, author: author, recorded_on: month.prev_month.beginning_of_month + 3.days,
                          general_notes: 'Mes anterior')
    create(:daily_record, recorded_on: month + 6.days)

    allow(FerrumPdf).to receive(:render_pdf) do |html:, **|
      rendered_html << html
      pdf
    end
  end

  it 'renders the monthly report and attaches one PDF' do
    described_class.perform_now(report_export.id)

    export = report_export.reload
    expect(export).to be_completed
    expect(export.pdf).to be_attached
    expect(export.pdf.download).to eq(pdf)
    expect(FerrumPdf).to have_received(:render_pdf)
      .with(hash_including(pdf_options: { format: :A4, print_background: true }))
  end

  it 'includes only the resident records of the requested month with all care data' do
    described_class.perform_now(report_export.id)

    expect(rendered_html.first).to include('Maria Exportada', 'Dormiu bem', 'Rascunho do mes', 'Rascunho')
    expect(rendered_html.first).not_to include('Maria Synthetic', 'Mes anterior')
  end

  it 'renders the report without the interactive filters' do
    described_class.perform_now(report_export.id)

    expect(rendered_html.first).to include('Histórico mensal')
    expect(rendered_html.first).not_to include('data-turbo-frame="monthly_records"')
  end

  it 'includes the medication administrations of the month in the PDF' do
    prescription = create(:medication_prescription, resident: resident, name: 'Losartana')
    november = Time.zone.local(2026, 11, 5, 8, 0)
    december = Time.zone.local(2026, 12, 5, 8, 0)
    create(:medication_administration, medication_prescription: prescription, scheduled_at: november)
    create(:medication_administration, medication_prescription: prescription, scheduled_at: december)

    described_class.perform_now(report_export.id)

    expect(rendered_html.first).to include('Losartana', I18n.l(november, format: :default))
    expect(rendered_html.first).not_to include(I18n.l(december, format: :default))
  end

  it 'is idempotent and does not render again when completed' do
    described_class.perform_now(report_export.id)
    described_class.perform_now(report_export.id)

    expect(FerrumPdf).to have_received(:render_pdf).once
    expect(ActiveStorage::Attachment.where(record: report_export).count).to eq(1)
    expect(report_export.reload).to be_completed
  end

  it 'marks the export failed after limited Chrome retries' do
    allow(FerrumPdf).to receive(:render_pdf).and_raise(Ferrum::BinaryNotFoundError.new('chrome indisponivel'))

    perform_enqueued_jobs { described_class.perform_later(report_export.id) }
    3.times { perform_enqueued_jobs(at: 1.day.from_now) }

    export = report_export.reload
    expect(export).to be_failed
    expect(export.error_code).to eq('chrome_unavailable')
  ensure
    clear_enqueued_jobs
  end

  it 'marks the export failed on a permanent render error' do
    allow(ApplicationController).to receive(:render).and_raise(RuntimeError, 'template quebrado')

    expect { described_class.perform_now(report_export.id) }.to raise_error(RuntimeError)

    export = report_export.reload
    expect(export).to be_failed
    expect(export.error_code).to eq('render_failed')
  end

  it 'generates a real PDF with Chrome', :smoke do
    allow(FerrumPdf).to receive(:render_pdf).and_call_original

    described_class.perform_now(report_export.id)

    expect(report_export.reload.pdf.download).to start_with('%PDF')
  end
end
