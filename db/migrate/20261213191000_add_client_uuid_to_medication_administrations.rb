class AddClientUuidToMedicationAdministrations < ActiveRecord::Migration[8.1]
  def up
    add_column :medication_administrations, :client_uuid, :uuid, default: -> { "gen_random_uuid()" }, null: false
    change_column_default :medication_administrations, :client_uuid, nil
    add_index :medication_administrations, :client_uuid, unique: true
  end

  def down
    remove_index :medication_administrations, :client_uuid
    remove_column :medication_administrations, :client_uuid
  end
end
