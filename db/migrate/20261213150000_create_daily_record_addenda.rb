class CreateDailyRecordAddenda < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_record_addenda do |t|
      t.references :daily_record, null: false, foreign_key: { on_delete: :restrict }
      t.references :author, null: false, foreign_key: { to_table: :users, on_delete: :restrict }
      t.text :content, null: false
      t.timestamps
    end

    add_check_constraint :daily_record_addenda,
                         "char_length(content) BETWEEN 1 AND 10000",
                         name: "daily_record_addenda_content_length"
  end
end
