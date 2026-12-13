class Api::V1::Offline::RoundPackagesController < Api::V1::Offline::BaseController
  def create
    authorize! :read, Resident

    recorded_on = parse_recorded_on
    return unless recorded_on

    residents = Resident.where(status: :active).order(:full_name, :id)
    records = DailyRecord.where(resident_id: residents.select(:id), recorded_on: recorded_on, shift: current_shift)
                         .includes(:daily_record_incidents)
                         .index_by(&:resident_id)
    residents = residents.to_a

    render json: {
      package_id: SecureRandom.uuid,
      recorded_on: recorded_on.iso8601,
      generated_at: Time.current.iso8601,
      expires_at: 24.hours.from_now.iso8601,
      residents: residents.map { |resident| serialize_resident(resident, records[resident.id]) }
    }
  end

  private

  def parse_recorded_on
    Date.iso8601(params.require(:recorded_on).to_s)
  rescue Date::Error
    render_error("invalid_payload", :unprocessable_content)
    nil
  end

  def serialize_resident(resident, record)
    {
      public_uuid: resident.public_uuid,
      full_name: resident.full_name,
      room_number: resident.room_number,
      daily_record: record&.offline_payload
    }
  end
end
