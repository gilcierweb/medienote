require 'rails_helper'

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
RSpec.describe MedicationSchedule, type: :model do
  subject(:schedule) { build(:medication_schedule) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:medication_prescription) }
  it { is_expected.to validate_presence_of(:time_of_day) }

  it 'rejects the same time twice in one prescription' do
    prescription = create(:medication_prescription)
    create(:medication_schedule, medication_prescription: prescription, time_of_day: '09:00')
    schedule.medication_prescription = prescription
    schedule.time_of_day = '09:00'

    expect(schedule).not_to be_valid
    expect(schedule.errors[:time_of_day]).to be_present
  end

  it 'allows the same time in another prescription' do
    create(:medication_schedule, time_of_day: '09:00')
    schedule.time_of_day = '09:00'

    expect(schedule).to be_valid
  end
end
