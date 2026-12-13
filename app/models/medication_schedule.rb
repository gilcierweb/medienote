# == Schema Information
#
# Table name: medication_schedules
#
#  id                         :bigint           not null, primary key
#  time_of_day                :time             not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  medication_prescription_id :bigint           not null
#
# Indexes
#
#  idx_on_medication_prescription_id_time_of_day_dd32ae4003  (medication_prescription_id,time_of_day) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (medication_prescription_id => medication_prescriptions.id) ON DELETE => restrict
#
class MedicationSchedule < ApplicationRecord
  belongs_to :medication_prescription

  validates :time_of_day, presence: true, uniqueness: { scope: :medication_prescription_id }
end
