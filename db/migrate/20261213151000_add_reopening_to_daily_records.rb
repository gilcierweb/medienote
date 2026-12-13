class AddReopeningToDailyRecords < ActiveRecord::Migration[8.1]
  def change
    add_column :daily_records, :reopened_at, :datetime
    add_column :daily_records, :reopen_reason, :text
    add_reference :daily_records, :reopened_by, foreign_key: { to_table: :users, on_delete: :restrict }
  end
end
