class AddClientUuidToMedicationPrescriptions < ActiveRecord::Migration[8.1]
  # Existing prescriptions get a database-generated uuid; new ones receive it
  # from ClientIdentifiable, so the temporary default is removed right after.
  def up
    add_column :medication_prescriptions, :client_uuid, :uuid, default: -> { "gen_random_uuid()" }, null: false
    change_column_default :medication_prescriptions, :client_uuid, nil
    add_index :medication_prescriptions, :client_uuid, unique: true
  end

  def down
    remove_index :medication_prescriptions, :client_uuid
    remove_column :medication_prescriptions, :client_uuid
  end
end
