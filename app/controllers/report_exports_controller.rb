class ReportExportsController < AuthenticatedController
  before_action :set_report_export, only: :show

  def create
    resident = Resident.find_by!(public_uuid: report_export_params[:resident_id])
    @report_export = resident.report_exports.new(
      requested_by: current_user,
      month: ReportExport.month_from_param(report_export_params[:month])
    )
    authorize! :create, @report_export
    unless @report_export.save
      return redirect_to resident_path(resident), alert: @report_export.errors.full_messages.to_sentence
    end

    begin
      MonthlyReportPdfJob.perform_later(@report_export.id)
    rescue StandardError
      @report_export.mark_failed!("queue_unavailable")
      return redirect_to report_export_path(@report_export), alert: t(".queue_unavailable")
    end

    redirect_to report_export_path(@report_export), notice: t(".requested")
  end

  def show
    authorize! :read, @report_export

    respond_to do |format|
      format.html
      format.pdf do
        unless @report_export.completed? && @report_export.pdf.attached?
          head :not_found
          next
        end

        response.headers["Cache-Control"] = "private, no-store"
        log_access(@report_export, "download")
        send_data @report_export.pdf.download,
                  filename: "relatorio-#{@report_export.month.strftime('%Y-%m')}.pdf",
                  type: "application/pdf",
                  disposition: "attachment"
      end
    end
  end

  private

  def set_report_export
    @report_export = ReportExport.find(params[:id])
  end

  def report_export_params
    params.require(:report_export).permit(:resident_id, :month)
  end
end
