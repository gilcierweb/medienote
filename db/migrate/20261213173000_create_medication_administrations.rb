class CreateMedicationAdministrations < ActiveRecord::Migration[8.1]
  def change
    create_table :medication_administrations do |t|
      t.references :medication_prescription, null: false, foreign_key: { on_delete: :restrict }, index: false
      t.references :administered_by, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.datetime :scheduled_at, null: false
      t.datetime :administered_at, null: false
      t.integer :status, limit: 2, null: false
      t.text :reason

      t.timestamps
    end

    add_index :medication_administrations, %i[medication_prescription_id scheduled_at],
              unique: true, name: "index_medication_administrations_on_prescription_and_time"
  end
end
