# Structured day summary for the family portal. It deliberately exposes no
# free text: notes and incident descriptions stay with the care team.
class FamilySummary
  attr_reader :resident, :dates

  def initialize(resident, dates: Date.current..Date.current)
    @resident = resident
    @dates = dates
  end

  def date
    dates.first
  end

  def rounds
    @rounds ||= resident.daily_records.completed
                        .where(recorded_on: dates)
                        .includes(:shift)
                        .order(:created_at, :id)
                        .to_a
  end

  def rounds_count
    rounds.size
  end

  def diaper_count
    rounds.sum { |record| record.diaper_count.to_i }
  end

  def medication_counts
    @medication_counts ||= MedicationAdministration
                           .where(medication_prescription_id: resident.medication_prescriptions.select(:id),
                                  scheduled_at: dates.first.beginning_of_day..dates.last.end_of_day)
                           .group(:status)
                           .count
  end

  def administered_medications_count
    medication_counts.fetch("administered", 0)
  end

  def refused_medications_count
    medication_counts.fetch("refused", 0)
  end

  # Only low severity is counted: medium and high events stay with the team
  # until the institution decides how much the family may see.
  def low_incidents_count
    DailyRecordIncident.joins(:daily_record)
                       .where(daily_records: { resident_id: resident.id, recorded_on: dates }, severity: :low)
                       .count
  end
end
