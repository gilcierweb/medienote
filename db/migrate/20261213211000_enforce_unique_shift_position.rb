class EnforceUniqueShiftPosition < ActiveRecord::Migration[8.1]
  def change
    add_index :shifts, :position, unique: true
  end
end
