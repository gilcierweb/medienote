class EnforceSingleActiveReportExport < ActiveRecord::Migration[8.1]
  # The model rejects a second export per resident and month (except after a
  # failure, so the retry button can create a new one). This partial index
  # closes the race for queued work: status 0 is pending and 1 processing.
  # Completed history is left untouched.
  def change
    add_index :report_exports, %i[resident_id month], unique: true, where: "status IN (0, 1)",
                                                      name: "index_report_exports_active_on_resident_id_and_month"
  end
end
