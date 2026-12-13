class AddShiftToDailyRecords < ActiveRecord::Migration[8.1]
  # Expand phase. The column stays nullable because records created before
  # shifts have no shift, and migrations do not invent or attribute domain data.
  # The application always sets a shift on new records; a later migration will
  # backfill the historical ones and enforce NOT NULL once shifts are validated.
  def change
    add_reference :daily_records, :shift, foreign_key: { on_delete: :restrict }

    remove_index :daily_records, column: %i[resident_id recorded_on]
    add_index :daily_records, %i[resident_id recorded_on shift_id], unique: true
  end
end
