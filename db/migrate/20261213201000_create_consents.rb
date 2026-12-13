class CreateConsents < ActiveRecord::Migration[8.1]
  def change
    create_table :consents do |t|
      t.references :subject, polymorphic: true, null: false
      t.integer :purpose, null: false
      t.integer :legal_basis, null: false
      t.references :granted_by, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.datetime :granted_at, null: false
      t.datetime :revoked_at
      t.text :evidence
      t.string :version

      t.timestamps
    end

    add_index :consents, %i[subject_type subject_id purpose]
  end
end
