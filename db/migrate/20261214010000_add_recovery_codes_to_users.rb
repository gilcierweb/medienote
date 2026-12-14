class AddRecoveryCodesToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :otp_recovery_codes, :jsonb, null: false, default: []
  end
end
