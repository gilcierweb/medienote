class CreateDataSubjectRequests < ActiveRecord::Migration[8.1]
  def change
    create_table :data_subject_requests do |t|
      t.references :resident, null: false, foreign_key: { on_delete: :restrict }
      t.integer :kind, null: false
      t.integer :status, null: false, default: 0
      t.datetime :received_at, null: false
      t.datetime :responded_at
      t.text :response_summary
      t.references :handled_by, foreign_key: { to_table: :users, on_delete: :restrict }

      t.timestamps
    end

    add_index :data_subject_requests, %i[status received_at]
  end
end
