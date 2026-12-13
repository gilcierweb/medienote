class CreateResidentAllergies < ActiveRecord::Migration[8.1]
  def change
    create_table :resident_allergies do |t|
      t.references :resident, null: false, foreign_key: { on_delete: :restrict }, index: false
      t.string :substance, null: false
      t.integer :severity, limit: 2, null: false
      t.text :reaction

      t.timestamps
    end

    add_index :resident_allergies, %i[resident_id substance], unique: true
  end
end
