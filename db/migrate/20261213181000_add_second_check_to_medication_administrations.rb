class AddSecondCheckToMedicationAdministrations < ActiveRecord::Migration[8.1]
  def change
    add_reference :medication_administrations, :second_check_by,
                  foreign_key: { to_table: :users, on_delete: :restrict }
    add_column :medication_administrations, :second_checked_at, :datetime
  end
end
