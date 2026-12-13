# == Schema Information
#
# Table name: medication_administrations
#
#  id                         :bigint           not null, primary key
#  administered_at            :datetime         not null
#  client_uuid                :uuid             not null
#  reason                     :text
#  scheduled_at               :datetime         not null
#  second_checked_at          :datetime
#  status                     :integer          not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  administered_by_id         :bigint           not null
#  medication_prescription_id :bigint           not null
#  second_check_by_id         :bigint
#
# Indexes
#
#  index_medication_administrations_on_administered_by_id     (administered_by_id)
#  index_medication_administrations_on_client_uuid            (client_uuid) UNIQUE
#  index_medication_administrations_on_prescription_and_time  (medication_prescription_id,scheduled_at) UNIQUE
#  index_medication_administrations_on_second_check_by_id     (second_check_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (administered_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (medication_prescription_id => medication_prescriptions.id) ON DELETE => restrict
#  fk_rails_...  (second_check_by_id => users.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :medication_administration do
    medication_prescription
    administered_by { association :user, :nurse }
    sequence(:scheduled_at) { |index| Time.zone.local(2026, 11, 5, 8, 0) + index.minutes }
    administered_at { scheduled_at + 10.minutes }
    status { :administered }
  end
end
