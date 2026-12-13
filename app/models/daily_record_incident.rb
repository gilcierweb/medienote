# == Schema Information
#
# Table name: daily_record_incidents
#
#  id              :bigint           not null, primary key
#  client_uuid     :uuid             not null
#  description     :text             not null
#  occurred_at     :datetime         not null
#  severity        :integer          default("low"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  daily_record_id :bigint           not null
#
# Indexes
#
#  idx_on_daily_record_id_occurred_at_479349bc16    (daily_record_id,occurred_at)
#  index_daily_record_incidents_on_client_uuid      (client_uuid) UNIQUE
#  index_daily_record_incidents_on_daily_record_id  (daily_record_id)
#
# Foreign Keys
#
#  fk_rails_...  (daily_record_id => daily_records.id) ON DELETE => restrict
#
class DailyRecordIncident < ApplicationRecord
  include ClientIdentifiable

  belongs_to :daily_record

  enum :severity, { low: 0, medium: 1, high: 2 }, validate: true

  validates :occurred_at, presence: true
  validates :description, presence: true, length: { maximum: 10_000 }

  def offline_payload
    { client_uuid: client_uuid, occurred_at: occurred_at.iso8601, severity: severity, description: description }
  end
end
