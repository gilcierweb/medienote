class CreateDailyRecordIncidents < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_record_incidents do |t|
      t.references :daily_record, null: false, foreign_key: { on_delete: :restrict }
      t.uuid :client_uuid, null: false
      t.datetime :occurred_at, null: false
      t.integer :severity, limit: 2, null: false, default: 0
      t.text :description, null: false

      t.timestamps
    end

    add_index :daily_record_incidents, :client_uuid, unique: true
    add_index :daily_record_incidents, %i[daily_record_id occurred_at]
    add_check_constraint :daily_record_incidents,
                         'char_length(description) BETWEEN 1 AND 10000',
                         name: 'daily_record_incidents_description_length'
  end
end
