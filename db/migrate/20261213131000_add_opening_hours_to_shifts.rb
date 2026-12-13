class AddOpeningHoursToShifts < ActiveRecord::Migration[8.1]
  def change
    add_column :shifts, :starts_at, :time
    add_column :shifts, :ends_at, :time
  end
end
