class AllowMedicationAdministrationReceipts < ActiveRecord::Migration[8.1]
  # A receipt belongs to exactly one synced record: a daily record or a
  # medication administration.
  def up
    add_reference :offline_sync_receipts, :medication_administration, foreign_key: { on_delete: :restrict }
    change_column_null :offline_sync_receipts, :daily_record_id, true
    add_check_constraint :offline_sync_receipts,
                         "num_nonnulls(daily_record_id, medication_administration_id) = 1",
                         name: "offline_sync_receipts_exactly_one_target"
  end

  def down
    remove_check_constraint :offline_sync_receipts, name: "offline_sync_receipts_exactly_one_target"
    change_column_null :offline_sync_receipts, :daily_record_id, false
    remove_reference :offline_sync_receipts, :medication_administration, foreign_key: true
  end
end
