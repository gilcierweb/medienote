class CreateMedicationSchedules < ActiveRecord::Migration[8.1]
  def change
    create_table :medication_schedules do |t|
      t.references :medication_prescription, null: false, foreign_key: { on_delete: :restrict }, index: false
      t.time :time_of_day, null: false

      t.timestamps
    end

    add_index :medication_schedules, %i[medication_prescription_id time_of_day], unique: true
  end
end
