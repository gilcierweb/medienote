module Residents
  class MedicationAdministrationsController < AuthenticatedController
    before_action :set_prescription

    def create
      @administration = @prescription.administrations.new(
        administration_params.merge(administered_by: current_user)
      )
      authorize! :create, @administration

      if @administration.save
        redirect_to prescription_url, notice: t(".success")
      else
        redirect_to prescription_url, alert: @administration.errors.full_messages.to_sentence
      end
    end

    def check
      @administration = @prescription.administrations.find(params[:id])
      authorize! :check, @administration

      if @administration.update(second_check_by: current_user, second_checked_at: Time.current)
        redirect_to prescription_url, notice: t(".checked")
      else
        redirect_to prescription_url, alert: @administration.errors.full_messages.to_sentence
      end
    end

    private

    def set_prescription
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
      @prescription = @resident.medication_prescriptions.find(params[:medication_prescription_id])
    end

    def prescription_url
      resident_medication_prescription_path(@resident, @prescription)
    end

    def administration_params
      params.require(:medication_administration).permit(:scheduled_at, :administered_at, :status, :reason)
    end
  end
end
