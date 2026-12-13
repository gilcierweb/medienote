require "ferrum"

class MonthlyReportPdfJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError

  retry_on Ferrum::Error, wait: :polynomially_longer, attempts: 3 do |job, _error|
    ReportExport.find_by(id: job.arguments.first)&.mark_failed!("chrome_unavailable")
  end

  def perform(report_export_id)
    report_export = ReportExport.find(report_export_id)
    return if report_export.completed?

    report_export.processing!
    pdf = FerrumPdf.render_pdf(
      html: report_html(report_export),
      pdf_options: { format: :A4, print_background: true }
    )
    report_export.pdf.attach(io: StringIO.new(pdf), filename: pdf_filename(report_export), content_type: "application/pdf")
    report_export.update!(status: :completed, error_code: nil)
  rescue Ferrum::Error
    raise
  rescue StandardError => error
    report_export&.mark_failed!("render_failed")
    raise error
  end

  private

  def report_html(report_export)
    daily_records = report_export.resident.daily_records
                                 .where(recorded_on: report_export.month.all_month)
                                 .includes(:daily_record_incidents, :shift, author: :profile, addenda: { author: :profile })
                                 .order(:recorded_on)

    ApplicationController.render(
      template: "reports/resident_monthly/show",
      layout: "pdf",
      assigns: { resident: report_export.resident, month: report_export.month, daily_records: daily_records,
                 medication_administrations: MedicationAdministration.monthly_for(report_export.resident,
                                                                                   report_export.month) }
    )
  end

  def pdf_filename(report_export)
    "relatorio-#{report_export.month.strftime('%Y-%m')}.pdf"
  end
end
