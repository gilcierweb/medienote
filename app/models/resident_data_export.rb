# Complete, readable copy of the personal data held for one resident,
# produced for a data subject access request. It never includes the identity
# of the professionals, internal record identifiers or audit metadata.
class ResidentDataExport
  def initialize(resident)
    @resident = resident
  end

  def as_json
    {
      generated_at: Time.current.iso8601,
      resident: resident_json,
      daily_records: daily_records_json,
      medication_prescriptions: prescriptions_json,
      allergies: allergies_json,
      consents: consents_json,
      data_subject_requests: requests_json,
      report_exports: exports_json
    }
  end

  private

  attr_reader :resident

  def resident_json
    {
      full_name: resident.full_name,
      birth_date: resident.birth_date,
      admission_on: resident.admission_on,
      room_number: resident.room_number,
      status: resident.status
    }
  end

  def daily_records_json
    resident.daily_records.includes(:shift, :daily_record_incidents, :addenda).order(:recorded_on, :id).map do |record|
      {
        recorded_on: record.recorded_on,
        shift: record.shift.name,
        status: record.status,
        appetite: record.appetite_status,
        hydration: record.hydration_status,
        hygiene: record.hygiene_status,
        sleep: record.sleep_status,
        mood: record.mood_status,
        elimination: record.elimination_status,
        diaper_count: record.diaper_count,
        general_notes: record.general_notes,
        incident_notes: record.incident_notes,
        completed_at: record.completed_at,
        incidents: record.daily_record_incidents.sort_by(&:occurred_at).map do |incident|
          { occurred_at: incident.occurred_at, severity: incident.severity, description: incident.description }
        end,
        addenda: record.addenda.sort_by(&:created_at).map do |addendum|
          { content: addendum.content, created_at: addendum.created_at }
        end
      }
    end
  end

  def prescriptions_json
    resident.medication_prescriptions.includes(:schedules, :administrations).order(:id).map do |prescription|
      {
        name: prescription.name,
        dose: prescription.dose,
        route: prescription.route,
        frequency: prescription.frequency,
        starts_on: prescription.starts_on,
        ends_on: prescription.ends_on,
        high_alert: prescription.high_alert?,
        source_document: prescription.source_document,
        notes: prescription.notes,
        discontinued_at: prescription.discontinued_at,
        discontinued_reason: prescription.discontinued_reason,
        schedules: prescription.schedules.sort_by(&:time_of_day).map { |schedule| schedule.time_of_day.strftime("%H:%M") },
        administrations: prescription.administrations.sort_by(&:scheduled_at).map do |administration|
          {
            scheduled_at: administration.scheduled_at,
            administered_at: administration.administered_at,
            status: administration.status,
            reason: administration.reason,
            second_checked_at: administration.second_checked_at
          }
        end
      }
    end
  end

  def allergies_json
    resident.allergies.order(:substance).map do |allergy|
      { substance: allergy.substance, severity: allergy.severity, reaction: allergy.reaction }
    end
  end

  def consents_json
    resident.consents.order(:granted_at, :id).map do |consent|
      {
        purpose: consent.purpose,
        legal_basis: consent.legal_basis,
        granted_at: consent.granted_at,
        revoked_at: consent.revoked_at,
        evidence: consent.evidence,
        version: consent.version
      }
    end
  end

  def requests_json
    resident.data_subject_requests.order(:received_at, :id).map do |request|
      {
        kind: request.kind,
        status: request.status,
        received_at: request.received_at,
        responded_at: request.responded_at,
        response_summary: request.response_summary
      }
    end
  end

  def exports_json
    resident.report_exports.order(:month, :id).map do |export|
      { month: export.month, status: export.status, created_at: export.created_at }
    end
  end
end
