# == Schema Information
#
# Table name: daily_record_addenda
#
#  id              :bigint           not null, primary key
#  content         :text             not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  author_id       :bigint           not null
#  daily_record_id :bigint           not null
#
# Indexes
#
#  index_daily_record_addenda_on_author_id        (author_id)
#  index_daily_record_addenda_on_daily_record_id  (daily_record_id)
#
# Foreign Keys
#
#  fk_rails_...  (author_id => users.id) ON DELETE => restrict
#  fk_rails_...  (daily_record_id => daily_records.id) ON DELETE => restrict
#
class DailyRecordAddendum < ApplicationRecord
  self.table_name = "daily_record_addenda"

  MAX_CONTENT_LENGTH = 10_000

  belongs_to :daily_record
  belongs_to :author, class_name: "User"

  audited

  validates :content, presence: true, length: { maximum: MAX_CONTENT_LENGTH }
  validate :daily_record_completed, on: :create

  private

  def daily_record_completed
    return if daily_record.nil? || daily_record.completed?

    errors.add(:daily_record, :must_be_completed)
  end
end
