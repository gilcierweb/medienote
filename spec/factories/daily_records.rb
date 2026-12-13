# == Schema Information
#
# Table name: daily_records
#
#  id                  :bigint           not null, primary key
#  appetite_status     :integer          default("not_observed"), not null
#  client_completed_at :datetime
#  client_created_at   :datetime
#  client_uuid         :uuid             not null
#  completed_at        :datetime
#  diaper_count        :integer
#  elimination_status  :integer          default("not_observed"), not null
#  general_notes       :text
#  hydration_status    :integer          default("not_observed"), not null
#  hygiene_status      :integer          default("not_observed"), not null
#  incident_notes      :text
#  lock_version        :integer          default(0), not null
#  mood_status         :integer          default("not_observed"), not null
#  recorded_on         :date             not null
#  sleep_status        :integer          default("not_observed"), not null
#  status              :integer          default("draft"), not null
#  synced_at           :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  author_id           :bigint           not null
#  resident_id         :bigint           not null
#
# Indexes
#
#  index_daily_records_on_author_id                    (author_id)
#  index_daily_records_on_client_uuid                  (client_uuid) UNIQUE
#  index_daily_records_on_resident_id                  (resident_id)
#  index_daily_records_on_resident_id_and_recorded_on  (resident_id,recorded_on) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (author_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :daily_record do
    resident
    author factory: %i[user nurse]
    recorded_on { Date.current }
    status { :draft }

    trait :completed do
      status { :completed }
      completed_at { Time.current }
    end
  end

  factory :daily_record_incident do
    daily_record
    occurred_at { Time.current }
    severity { :low }
    description { 'Synthetic incident' }
  end
end
