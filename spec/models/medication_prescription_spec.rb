require 'rails_helper'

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
RSpec.describe MedicationPrescription, type: :model do
  subject(:prescription) { build(:medication_prescription) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:resident) }
  it { is_expected.to belong_to(:prescribed_by).class_name('User') }
  it { is_expected.to belong_to(:discontinued_by).class_name('User').optional }
  it { is_expected.to have_many(:schedules).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:dose) }
  it { is_expected.to validate_presence_of(:starts_on) }

  it 'maps routes to smallint values' do
    expect(prescription).to define_enum_for(:route)
      .with_values(oral: 0, topical: 1, ocular: 2, nasal: 3, inhaled: 4,
                   subcutaneous: 5, intramuscular: 6, intravenous: 7, rectal: 8)
      .backed_by_column_of_type(:integer)
  end

  it 'maps frequencies to smallint values' do
    expect(prescription).to define_enum_for(:frequency)
      .with_values(scheduled: 0, as_needed: 1, once: 2)
      .backed_by_column_of_type(:integer)
  end

  it 'rejects an end date before the start date' do
    prescription.ends_on = prescription.starts_on - 1.day

    expect(prescription).not_to be_valid
    expect(prescription.errors[:ends_on]).to be_present
  end

  it 'requires at least one schedule for a scheduled prescription' do
    prescription.schedules.clear

    expect(prescription).not_to be_valid
    expect(prescription.errors[:schedules]).to be_present
  end

  it 'accepts no schedule for an as-needed prescription' do
    prescription.frequency = :as_needed
    prescription.schedules.clear

    expect(prescription).to be_valid
  end

  it 'is not high alert by default' do
    expect(prescription).not_to be_high_alert
  end

  it 'assigns a client uuid on create' do
    prescription.save!

    expect(prescription.client_uuid).to be_present
  end

  it 'requires the source document' do
    prescription.source_document = ''

    expect(prescription).not_to be_valid
    expect(prescription.errors[:source_document]).to be_present
  end

  it 'is active until discontinued' do
    expect(prescription).to be_active

    prescription.discontinued_at = Time.current
    prescription.discontinued_by = create(:user, :manager)
    prescription.discontinued_reason = 'Suspensa pela enfermagem'

    expect(prescription).not_to be_active
    expect(prescription).to be_valid
  end

  it 'requires a reason when discontinued' do
    prescription.discontinued_at = Time.current

    expect(prescription).not_to be_valid
    expect(prescription.errors[:discontinued_reason]).to be_present
  end

  it 'requires who discontinued it' do
    prescription.discontinued_at = Time.current
    prescription.discontinued_reason = 'Suspensa pela enfermagem'

    expect(prescription).not_to be_valid
    expect(prescription.errors[:discontinued_by]).to be_present
  end
end
