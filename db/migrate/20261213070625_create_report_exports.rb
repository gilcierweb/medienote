class CreateReportExports < ActiveRecord::Migration[8.1]
  def change
    create_table :report_exports do |t|
      t.references :resident, null: false, foreign_key: true
      t.references :requested_by, null: false, foreign_key: { to_table: :users }
      t.date :month, null: false
      t.integer :status, limit: 2, null: false, default: 0
      t.string :error_code

      t.timestamps
    end

    add_index :report_exports, %i[status created_at]
    add_index :report_exports, %i[resident_id month]
  end
end
