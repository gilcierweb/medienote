class CreateFamilyMembers < ActiveRecord::Migration[8.1]
  def change
    create_table :family_members do |t|
      t.references :resident, null: false, foreign_key: { on_delete: :restrict }
      t.references :user, null: false, foreign_key: { on_delete: :restrict }
      t.references :authorized_by, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.integer :relationship, null: false
      t.datetime :authorized_at, null: false
      t.datetime :revoked_at

      t.timestamps
    end

    add_index :family_members, %i[resident_id user_id], unique: true, where: "revoked_at IS NULL",
              name: "index_family_members_on_active_resident_and_user"
  end
end
