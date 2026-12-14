# Fixed-time medication agenda for one resident: the next scheduled dose and
# how many doses of the day are already late.
class MedicationAgenda
  attr_reader :resident, :now

  def initialize(resident, now: Time.current)
    @resident = resident
    @now = now
  end

  def prescriptions
    @prescriptions ||= resident.medication_prescriptions.active.includes(:schedules).to_a
  end

  # Returns [time, prescription] for the next dose, or nil.
  def next_dose
    todays_scheduled.find { |time, _| time >= now } || scheduled_for(Date.current + 1).first
  end

  def overdue_count
    todays_scheduled.count { |time, prescription| time < now && !administered?(prescription, time) }
  end

  private

  def todays_scheduled
    @todays_scheduled ||= scheduled_for(Date.current)
  end

  def scheduled_for(date)
    prescriptions.flat_map do |prescription|
      prescription.schedules.map { |schedule| [ time_on(schedule.time_of_day, date), prescription ] }
    end.sort_by(&:first)
  end

  def administered?(prescription, time)
    administered_doses.include?([ prescription.id, time ])
  end

  # One query for the day instead of eager loading every administration.
  def administered_doses
    @administered_doses ||= MedicationAdministration
                            .where(medication_prescription_id: prescriptions.map(&:id),
                                   scheduled_at: Date.current.all_day)
                            .pluck(:medication_prescription_id, :scheduled_at)
  end

  def time_on(time_of_day, date)
    Time.zone.local(date.year, date.month, date.day, time_of_day.hour, time_of_day.min)
  end
end
