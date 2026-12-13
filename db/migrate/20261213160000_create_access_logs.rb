class CreateAccessLogs < ActiveRecord::Migration[8.1]
  def change
    create_table :access_logs do |t|
      t.references :user, null: false, foreign_key: { on_delete: :restrict }
      t.string :resource_type, null: false
      t.bigint :resource_id
      t.string :action, null: false
      t.string :ip_address
      t.string :user_agent
      t.datetime :created_at, null: false
    end

    add_index :access_logs, %i[resource_type resource_id]
    add_index :access_logs, %i[user_id created_at]
    add_index :access_logs, :created_at
  end
end
