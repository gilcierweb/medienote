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
FactoryBot.define do
  factory :daily_record_addendum do
    daily_record { association :daily_record, status: :completed, completed_at: Time.current }
    author { association :user, :nurse }
    content { 'Aditivo sintético' }
  end
end
