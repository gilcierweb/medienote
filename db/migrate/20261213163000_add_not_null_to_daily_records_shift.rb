class AddNotNullToDailyRecordsShift < ActiveRecord::Migration[8.1]
  # Contract phase of the shift expand/contract. Every daily record belongs to
  # a shift; a record without one cannot be scoped to a round or a report.
  # Environments with historical nulls must be backfilled before this runs.
  def change
    change_column_null :daily_records, :shift_id, false
  end
end
