class CreateOfflineSyncReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :offline_sync_receipts do |t|
      t.references :user, null: false, foreign_key: { on_delete: :restrict }, index: false
      t.references :daily_record, null: false, foreign_key: { on_delete: :restrict }
      t.uuid :client_mutation_id, null: false
      t.string :payload_digest, null: false
      t.integer :status, limit: 2, null: false, default: 0
      t.integer :lock_version, null: false, default: 0

      t.timestamps
    end

    add_index :offline_sync_receipts, %i[user_id client_mutation_id], unique: true
  end
end
