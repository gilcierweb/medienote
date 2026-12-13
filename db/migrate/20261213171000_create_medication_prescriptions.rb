class CreateMedicationPrescriptions < ActiveRecord::Migration[8.1]
  def change
    create_table :medication_prescriptions do |t|
      t.references :resident, null: false, foreign_key: { on_delete: :restrict }
      t.references :prescribed_by, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.references :discontinued_by, foreign_key: { to_table: :users, on_delete: :restrict }
      t.string :name, null: false
      t.string :dose, null: false
      t.integer :route, limit: 2, null: false
      t.integer :frequency, limit: 2, null: false
      t.date :starts_on, null: false
      t.date :ends_on
      t.text :notes
      t.datetime :discontinued_at
      t.text :discontinued_reason

      t.timestamps
    end
  end
end
