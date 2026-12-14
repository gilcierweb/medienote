module Residents
  class DataSubjectRequestsController < AuthenticatedController
    before_action :set_resident
    before_action :set_request, only: %i[show update export]

    def index
      authorize! :read, DataSubjectRequest

      @requests = @resident.data_subject_requests.includes(:handled_by).order(received_at: :desc, id: :desc)
      @consents = @resident.consents.includes(:granted_by).order(granted_at: :desc, id: :desc)
      @consent = Consent.new
      @inventory_rows = ResidentDataInventory.new(@resident).rows
    end

    def new
      @data_subject_request = @resident.data_subject_requests.new(kind: :access, received_at: Time.current)
      authorize! :create, @data_subject_request
    end

    def create
      @data_subject_request = @resident.data_subject_requests.new(request_params)
      authorize! :create, @data_subject_request

      if @data_subject_request.save
        redirect_to resident_data_subject_request_path(@resident, @data_subject_request), notice: t(".success")
      else
        render :new, status: :unprocessable_content
      end
    end

    def show
      authorize! :read, @data_subject_request
    end

    # Complete subject access export as JSON or PDF. The read itself is part
    # of the privacy trail, so it is logged only when the file is delivered.
    def export
      authorize! :read, @data_subject_request
      unless @data_subject_request.access?
        return redirect_to resident_data_subject_request_path(@resident, @data_subject_request),
                           alert: t(".not_access")
      end

      @export_data = ResidentDataExport.new(@resident).as_json

      respond_to do |format|
        format.json { send_export_json }
        format.pdf { send_export_pdf }
      end
    end

    def update
      authorize! :update, @data_subject_request
      @data_subject_request.assign_attributes(request_params)
      record_response

      if @data_subject_request.save
        redirect_to resident_data_subject_request_path(@resident, @data_subject_request), notice: t(".success")
      else
        render :show, status: :unprocessable_content
      end
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end

    def set_request
      @data_subject_request = @resident.data_subject_requests.find(params[:id])
    end

    # Closing a request always leaves who answered and when; the summary itself
    # is typed by the manager and validated by the model.
    def record_response
      return unless @data_subject_request.closed?

      @data_subject_request.responded_at ||= Time.current
      @data_subject_request.handled_by ||= current_user
    end

    def request_params
      params.require(:data_subject_request).permit(:kind, :status, :received_at, :responded_at, :response_summary)
    end

    def send_export_json
      log_access(@data_subject_request, "download")
      send_data @export_data.to_json, filename: export_filename(:json), type: :json
    end

    def send_export_pdf
      html = render_to_string(template: "residents/data_subject_requests/export", formats: [ :html ],
                              layout: "pdf", locals: { data: @export_data })
      pdf = FerrumPdf.render_pdf(html: html, pdf_options: { format: :A4, print_background: true })

      log_access(@data_subject_request, "download")
      send_data pdf, filename: export_filename(:pdf), type: "application/pdf", disposition: "attachment"
    rescue Ferrum::Error
      redirect_to resident_data_subject_request_path(@resident, @data_subject_request), alert: t(".pdf_unavailable")
    end

    def export_filename(extension)
      "dados-residente-#{@resident.public_uuid}-#{Date.current.iso8601}.#{extension}"
    end
  end
end
