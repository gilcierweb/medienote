class AddIncidentNotesToDailyRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :daily_records, :incident_notes, :text
    add_check_constraint :daily_records,
                         "incident_notes IS NULL OR char_length(incident_notes) <= 10000",
                         name: "daily_records_incident_notes_length"
  end
end
