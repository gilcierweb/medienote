# Read-only description of the personal data held for one resident: what
# exists, where it lives, why it is processed and how long it is kept.
class ResidentDataInventory
  Row = Data.define(:key, :count, :retention) do
    def configurable_retention?
      retention == :configurable
    end
  end

  def initialize(resident)
    @resident = resident
  end

  def rows
    [
      row(:daily_records, resident.daily_records),
      row(:incidents, DailyRecordIncident.where(daily_record: resident.daily_records)),
      row(:medication_prescriptions, resident.medication_prescriptions),
      row(:medication_administrations,
          MedicationAdministration.where(medication_prescription: resident.medication_prescriptions)),
      row(:allergies, resident.allergies),
      row(:report_exports, resident.report_exports, :configurable),
      row(:consents, resident.consents),
      row(:data_subject_requests, resident.data_subject_requests)
    ]
  end

  private

  attr_reader :resident

  def row(key, scope, retention = :kept)
    Row.new(key: key, count: scope.count, retention: retention)
  end
end
