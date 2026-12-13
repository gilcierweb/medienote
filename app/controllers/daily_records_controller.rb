class DailyRecordsController < AuthenticatedController
  before_action :set_daily_record, only: %i[show edit update]
  before_action :set_shift, only: %i[index new create]

  def index
    authorize! :read, DailyRecord
    @residents = Resident.active.order(:full_name, :id)
    @records_by_resident = DailyRecord.where(recorded_on: Date.current, shift: @shift).index_by(&:resident_id)
  end

  def show
    authorize! :read, @daily_record
    @addenda = @daily_record.addenda.includes(author: :profile)
  end

  def new
    @resident = find_resident!
    existing = DailyRecord.find_by(resident: @resident, recorded_on: Date.current, shift: @shift)

    if existing
      redirect_to edit_daily_record_path(existing), notice: t(".existing_record")
      return
    end

    @daily_record = DailyRecord.new(resident: @resident, shift: @shift)
    authorize! :new, @daily_record
  end

  def create
    @resident = find_resident!
    @daily_record = DailyRecord.new(daily_record_params)
    @daily_record.resident = @resident
    @daily_record.author = current_user
    @daily_record.shift = @shift
    @daily_record.recorded_on = Date.current
    authorize! :create, @daily_record

    if @daily_record.save
      follow_round
    elsif @daily_record.errors.of_kind?(:resident_id, :taken)
      open_existing_record
    else
      render_form_errors(:new)
    end
  rescue ActiveRecord::RecordNotUnique
    open_existing_record
  end

  def edit
    authorize! :update, @daily_record
  end

  def update
    authorize! :update, @daily_record
    @daily_record.assign_attributes(daily_record_params)

    if completing?
      @daily_record.status = :completed
      @daily_record.completed_at = Time.current
    end

    if @daily_record.save
      follow_round
    else
      render_form_errors(:edit)
    end
  end

  private

  def set_daily_record
    @daily_record = DailyRecord.includes(:resident, :daily_record_incidents).find(params[:id])
  end

  def set_shift
    @shift = Shift.find_by(id: params[:shift_id]) || current_shift
    @shifts = Shift.active.ordered
  end

  def find_resident!
    Resident.find_by!(public_uuid: params[:resident])
  end

  def daily_record_params
    params.require(:daily_record).permit(
      :appetite_status, :hydration_status, :hygiene_status, :sleep_status,
      :mood_status, :elimination_status, :general_notes, :diaper_count, :audit_comment,
      daily_record_incidents_attributes: %i[id occurred_at severity description _destroy]
    )
  end

  def completing?
    params[:commit] == "complete"
  end

  def follow_round
    next_resident_uuid = next_active_resident_uuid

    case params[:commit]
    when "next", "complete"
      if next_resident_uuid
        redirect_to new_daily_record_path(resident: next_resident_uuid, shift_id: @shift&.id), notice: t(".saved")
      else
        redirect_to daily_records_path, notice: t("daily_records.round_complete")
      end
    else
      redirect_to daily_record_path(@daily_record), notice: t(".saved")
    end
  end

  def next_active_resident_uuid
    ordered_residents = Resident.active.order(:full_name, :id).pluck(:id, :public_uuid)
    position = ordered_residents.index { |(id, _public_uuid)| id == @daily_record.resident_id }

    ordered_residents[(position || -1) + 1]&.last
  end

  def open_existing_record
    existing = DailyRecord.find_by!(resident: @resident, recorded_on: Date.current, shift: @shift)

    redirect_to edit_daily_record_path(existing), alert: t(".already_exists")
  end

  def render_form_errors(template)
    respond_to do |format|
      format.html { render template, status: :unprocessable_content }
      format.turbo_stream do
        render turbo_stream: turbo_stream.replace(
          "daily_record_form",
          partial: "form",
          locals: { daily_record: @daily_record }
        ), status: :unprocessable_content
      end
    end
  end
end
