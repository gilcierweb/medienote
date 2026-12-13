module Residents
  class ConsentsController < AuthenticatedController
    before_action :set_resident

    def create
      @consent = @resident.consents.new(
        consent_params.merge(granted_by: current_user, granted_at: Time.current)
      )
      authorize! :create, @consent

      if @consent.save
        redirect_to resident_data_subject_requests_path(@resident), notice: t(".success")
      else
        redirect_to resident_data_subject_requests_path(@resident),
                    alert: @consent.errors.full_messages.to_sentence
      end
    end

    def revoke
      @consent = @resident.consents.find(params[:id])
      authorize! :update, @consent
      return redirect_to(privacy_url, alert: t(".already")) if @consent.revoked?

      @consent.update!(revoked_at: Time.current)
      redirect_to privacy_url, notice: t(".success")
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end

    def privacy_url
      resident_data_subject_requests_path(@resident)
    end

    def consent_params
      params.require(:consent).permit(:purpose, :legal_basis, :evidence, :version)
    end
  end
end
