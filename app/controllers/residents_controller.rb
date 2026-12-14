class ResidentsController < AuthenticatedController
  include Pagy::Method

  before_action :set_resident, only: %i[show edit update]

  def index
    authorize! :read, Resident
    @pagy, @residents = pagy(:offset, filtered_residents, limit: 10)
  end

  def show
    authorize! :read, @resident
    log_access(@resident, "view")

    @current_shift = current_shift
    @today_record = @current_shift && DailyRecord.find_by(resident: @resident, recorded_on: Date.current, shift: @current_shift)
    @last_completed_record = @resident.daily_records.completed.includes(:shift)
                                    .order(recorded_on: :desc, completed_at: :desc).first
    @recent_incidents = DailyRecordIncident.joins(:daily_record)
                                           .where(daily_records: { resident_id: @resident.id })
                                           .includes(:daily_record)
                                           .order(occurred_at: :desc).limit(3)
    @active_allergies = @resident.allergies.order(:substance).to_a if can?(:read, ResidentAllergy)
    if can?(:read, MedicationPrescription)
      @active_prescriptions = @resident.medication_prescriptions.active.includes(:schedules).order(:name).to_a
      @medication_agenda = MedicationAgenda.new(@resident)
    end
  end

  def new
    @resident = Resident.new
    authorize! :create, @resident
  end

  def create
    @resident = Resident.new(resident_params)
    authorize! :create, @resident

    if @resident.save
      redirect_to resident_path(@resident), notice: t(".success")
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    authorize! :update, @resident
  end

  def update
    authorize! :update, @resident

    if @resident.update(resident_params)
      redirect_to resident_path(@resident), notice: t(".success"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def set_resident
    @resident = Resident.find_by!(public_uuid: params[:id])
  end

  def filtered_residents
    residents = Resident.with_attached_photo.order(:status, :full_name, :id)
    residents = residents.where(status: params[:status]) if params[:status].present?
    residents = residents.where("unaccent(full_name) ILIKE unaccent(?)", like_pattern(params[:q])) if params[:q].present?
    residents
  end

  def resident_params
    params.expect(resident: %i[full_name birth_date admission_on room_number status photo])
  end
end
