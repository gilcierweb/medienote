# == Schema Information
#
# Table name: medication_prescriptions
#
#  id                  :bigint           not null, primary key
#  client_uuid         :uuid             not null
#  discontinued_at     :datetime
#  discontinued_reason :text
#  dose                :string           not null
#  ends_on             :date
#  frequency           :integer          not null
#  high_alert          :boolean          default(FALSE), not null
#  name                :string           not null
#  notes               :text
#  route               :integer          not null
#  source_document     :string
#  starts_on           :date             not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  discontinued_by_id  :bigint
#  prescribed_by_id    :bigint           not null
#  resident_id         :bigint           not null
#
# Indexes
#
#  index_medication_prescriptions_on_client_uuid         (client_uuid) UNIQUE
#  index_medication_prescriptions_on_discontinued_by_id  (discontinued_by_id)
#  index_medication_prescriptions_on_prescribed_by_id    (prescribed_by_id)
#  index_medication_prescriptions_on_resident_id         (resident_id)
#
# Foreign Keys
#
#  fk_rails_...  (discontinued_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (prescribed_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :medication_prescription do
    resident
    prescribed_by { association :user, :nurse }
    name { 'Losartana' }
    dose { '50 mg' }
    route { :oral }
    frequency { :scheduled }
    starts_on { Date.current }
    source_document { 'Prescrição médica - Dr. Synthetic - CRM 0000' }

    after(:build) do |prescription|
      prescription.schedules.build(time_of_day: '08:00') if prescription.schedules.empty?
    end

    trait :high_alert do
      high_alert { true }
    end
  end

  factory :medication_schedule do
    medication_prescription
    time_of_day { '12:00' }
  end
end
