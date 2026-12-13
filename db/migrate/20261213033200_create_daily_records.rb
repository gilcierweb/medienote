class CreateDailyRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_records do |t|
      t.uuid :client_uuid, null: false
      t.references :resident, null: false, foreign_key: { on_delete: :restrict }
      t.references :author, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.date :recorded_on, null: false
      t.integer :status, limit: 2, null: false, default: 0
      t.integer :appetite_status, limit: 2, null: false, default: 0
      t.integer :hydration_status, limit: 2, null: false, default: 0
      t.integer :hygiene_status, limit: 2, null: false, default: 0
      t.integer :sleep_status, limit: 2, null: false, default: 0
      t.integer :mood_status, limit: 2, null: false, default: 0
      t.integer :elimination_status, limit: 2, null: false, default: 0
      t.text :general_notes
      t.integer :diaper_count
      t.datetime :completed_at
      t.integer :lock_version, null: false, default: 0
      t.datetime :client_created_at
      t.datetime :client_completed_at
      t.datetime :synced_at

      t.timestamps
    end

    add_index :daily_records, :client_uuid, unique: true
    add_index :daily_records, %i[resident_id recorded_on], unique: true

    add_check_constraint :daily_records,
                         'diaper_count IS NULL OR diaper_count >= 0',
                         name: 'daily_records_diaper_count_non_negative'
    add_check_constraint :daily_records,
                         'general_notes IS NULL OR char_length(general_notes) <= 10000',
                         name: 'daily_records_general_notes_length'
    add_check_constraint :daily_records,
                         '(status = 0 AND completed_at IS NULL) OR (status = 1 AND completed_at IS NOT NULL)',
                         name: 'daily_records_status_completed_at'
  end
end
