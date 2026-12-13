class CreateResidents < ActiveRecord::Migration[8.1]
  def change
    create_table :residents do |t|
      t.uuid :public_uuid, null: false
      t.string :full_name, null: false
      t.date :birth_date
      t.date :admission_on
      t.string :room_number
      t.integer :status, limit: 2, null: false, default: 0

      t.timestamps
    end

    add_index :residents, :public_uuid, unique: true
    add_index :residents, %i[status full_name id]
  end
end
