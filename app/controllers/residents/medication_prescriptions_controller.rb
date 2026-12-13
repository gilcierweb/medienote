module Residents
  class MedicationPrescriptionsController < AuthenticatedController
    before_action :set_resident

    def index
      authorize! :read, MedicationPrescription

      @prescriptions = @resident.medication_prescriptions
                                .includes(:schedules)
                                .order(discontinued_at: :desc, starts_on: :desc, id: :desc)
      @allergies = @resident.allergies.order(:substance)
      @allergy = ResidentAllergy.new
    end

    def new
      @prescription = @resident.medication_prescriptions.new(
        prescribed_by: current_user, starts_on: Date.current, route: :oral, frequency: :scheduled
      )
      authorize! :create, @prescription
      3.times { @prescription.schedules.build }
    end

    def create
      @prescription = @resident.medication_prescriptions.new(
        prescription_params.merge(prescribed_by: current_user)
      )
      authorize! :create, @prescription

      if @prescription.save
        redirect_to resident_medication_prescription_path(@resident, @prescription), notice: t(".success")
      else
        render :new, status: :unprocessable_content
      end
    end

    def show
      @prescription = @resident.medication_prescriptions
                               .includes(:prescribed_by, :schedules)
                               .find(params[:id])
      authorize! :read, @prescription

      @allergies = @resident.allergies.order(:substance)
      @administrations = @prescription.administrations.includes(:administered_by).order(scheduled_at: :desc)
      @administration = MedicationAdministration.new(
        medication_prescription: @prescription, scheduled_at: Time.current,
        administered_at: Time.current, status: :administered
      )
    end

    def discontinue
      @prescription = @resident.medication_prescriptions.find(params[:id])
      authorize! :discontinue, @prescription
      return redirect_to(prescription_url, alert: t(".already")) unless @prescription.active?

      reason = params[:discontinued_reason].to_s.strip
      return redirect_to(prescription_url, alert: t(".reason_required")) if reason.blank?

      @prescription.assign_attributes(discontinued_at: Time.current, discontinued_by: current_user,
                                      discontinued_reason: reason)

      if @prescription.save
        redirect_to prescription_url, notice: t(".success")
      else
        redirect_to prescription_url, alert: @prescription.errors.full_messages.to_sentence
      end
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end

    def prescription_url
      resident_medication_prescription_path(@resident, @prescription)
    end

    def prescription_params
      params.require(:medication_prescription).permit(
        :name, :dose, :route, :frequency, :starts_on, :ends_on, :notes, :high_alert, :source_document,
        schedules_attributes: %i[time_of_day]
      )
    end
  end
end
