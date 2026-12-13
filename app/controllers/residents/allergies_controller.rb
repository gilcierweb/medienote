module Residents
  class AllergiesController < AuthenticatedController
    before_action :set_resident

    def create
      @allergy = @resident.allergies.new(allergy_params)
      authorize! :create, @allergy

      if @allergy.save
        redirect_to resident_medication_prescriptions_path(@resident), notice: t(".success")
      else
        redirect_to resident_medication_prescriptions_path(@resident),
                    alert: @allergy.errors.full_messages.to_sentence
      end
    end

    def destroy
      @allergy = @resident.allergies.find(params[:id])
      authorize! :destroy, @allergy
      @allergy.destroy!

      redirect_to resident_medication_prescriptions_path(@resident), notice: t(".success")
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end

    def allergy_params
      params.require(:resident_allergy).permit(:substance, :severity, :reaction)
    end
  end
end
