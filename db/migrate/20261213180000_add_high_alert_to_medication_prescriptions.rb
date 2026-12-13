class AddHighAlertToMedicationPrescriptions < ActiveRecord::Migration[8.1]
  def change
    add_column :medication_prescriptions, :high_alert, :boolean, null: false, default: false
  end
end
