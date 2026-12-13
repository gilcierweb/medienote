class DailyRecordAddendum < ApplicationRecord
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
