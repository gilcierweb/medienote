FactoryBot.define do
  factory :daily_record_addendum do
    daily_record { association :daily_record, status: :completed, completed_at: Time.current }
    author { association :user, :nurse }
    content { 'Aditivo sintético' }
  end
end
