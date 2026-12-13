class Api::V1::Offline::RoundPackagesController < Api::V1::Offline::BaseController
  def create
    authorize! :read, Resident

    recorded_on = parse_recorded_on
    return unless recorded_on

    residents = Resident.where(status: :active).order(:full_name, :id)
    records = DailyRecord.where(resident_id: residents.select(:id), recorded_on: recorded_on)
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
      daily_record: record && serialize_record(record)
    }
  end

  def serialize_record(record)
    {
      client_uuid: record.client_uuid,
      lock_version: record.lock_version,
      values: serialize_values(record)
    }
  end

  # incident_notes is a contract field without a column yet; it is always null until a migration adds it.
  def serialize_values(record)
    {
      status: record.status,
      appetite_status: record.appetite_status,
      hydration_status: record.hydration_status,
      hygiene_status: record.hygiene_status,
      sleep_status: record.sleep_status,
      mood_status: record.mood_status,
      elimination_status: record.elimination_status,
      general_notes: record.general_notes,
      incident_notes: nil,
      diaper_count: record.diaper_count,
      incidents: record.daily_record_incidents.order(:occurred_at).map do |incident|
        {
          client_uuid: incident.client_uuid,
          occurred_at: incident.occurred_at.iso8601,
          severity: incident.severity,
          description: incident.description
        }
      end
    }
  end
end
