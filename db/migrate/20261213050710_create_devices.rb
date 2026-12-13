class CreateDevices < ActiveRecord::Migration[8.1]
  def change
    create_table :devices do |t|
      t.references :user, null: false, foreign_key: { on_delete: :restrict }, index: false
      t.uuid :device_id, null: false
      t.string :secret_digest, null: false
      t.datetime :last_used_at
      t.datetime :expires_at, null: false
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :devices, :device_id, unique: true
    add_index :devices, %i[user_id revoked_at]
  end
end
