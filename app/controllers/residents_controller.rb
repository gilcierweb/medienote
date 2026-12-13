class ResidentsController < ApplicationController
  include Pagy::Method

  before_action :authenticate_user!
  before_action :set_resident, only: %i[show edit update]

  def index
    authorize! :read, Resident
    @pagy, @residents = pagy(:offset, filtered_residents, limit: 10)
  end

  def show
    authorize! :read, @resident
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
    residents = Resident.order(:status, :full_name, :id)
    residents = residents.where(status: params[:status]) if params[:status].present?
    residents = residents.where("full_name ILIKE ?", "%#{params[:q]}%") if params[:q].present?
    residents
  end

  def resident_params
    params.expect(resident: %i[full_name birth_date admission_on room_number status photo])
  end
end
