require 'rails_helper'

# == Schema Information
#
# Table name: medication_administrations
#
#  id                         :bigint           not null, primary key
#  administered_at            :datetime         not null
#  reason                     :text
#  scheduled_at               :datetime         not null
#  status                     :integer          not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  administered_by_id         :bigint           not null
#  medication_prescription_id :bigint           not null
#
# Indexes
#
#  index_medication_administrations_on_administered_by_id     (administered_by_id)
#  index_medication_administrations_on_prescription_and_time  (medication_prescription_id,scheduled_at) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (administered_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (medication_prescription_id => medication_prescriptions.id) ON DELETE => restrict
#
RSpec.describe MedicationAdministration, type: :model do
  subject(:administration) { build(:medication_administration) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:medication_prescription) }
  it { is_expected.to belong_to(:administered_by).class_name('User') }
  it { is_expected.to validate_presence_of(:scheduled_at) }
  it { is_expected.to validate_presence_of(:administered_at) }

  it 'maps statuses to smallint values' do
    expect(administration).to define_enum_for(:status)
      .with_values(administered: 0, refused: 1, omitted: 2, held: 3)
      .backed_by_column_of_type(:integer)
  end

  it 'rejects the same scheduled time twice for one prescription' do
    existing = create(:medication_administration, scheduled_at: Time.zone.local(2026, 11, 5, 8, 0))
    administration.medication_prescription = existing.medication_prescription
    administration.scheduled_at = existing.scheduled_at

    expect(administration).not_to be_valid
    expect(administration.errors[:scheduled_at]).to be_present
  end

  it 'requires a reason when the dose is not administered' do
    administration.status = :refused
    administration.reason = ''

    expect(administration).not_to be_valid
    expect(administration.errors[:reason]).to be_present
  end

  it 'accepts an administered dose without a reason' do
    administration.status = :administered
    administration.reason = nil

    expect(administration).to be_valid
  end

  it 'blocks an administered dose matching a resident allergy without an override' do
    resident = create(:resident)
    create(:resident_allergy, resident: resident, substance: 'Dipirona', severity: :severe)
    prescription = create(:medication_prescription, resident: resident, name: 'Dipirona 500mg')
    administration = build(:medication_administration, medication_prescription: prescription,
                                                       status: :administered, reason: nil)

    expect(administration).not_to be_valid
    expect(administration.errors[:reason]).to be_present
  end

  it 'accepts the allergy conflict with a documented override' do
    resident = create(:resident)
    create(:resident_allergy, resident: resident, substance: 'Dipirona', severity: :severe)
    prescription = create(:medication_prescription, resident: resident, name: 'Dipirona 500mg')
    administration = build(:medication_administration, medication_prescription: prescription,
                                                       status: :administered,
                                                       reason: 'Prescrita pela médica após avaliação')

    expect(administration).to be_valid
  end

  it 'does not flag an unrelated allergy' do
    resident = create(:resident)
    create(:resident_allergy, resident: resident, substance: 'Penicilina')
    prescription = create(:medication_prescription, resident: resident, name: 'Losartana')
    administration = build(:medication_administration, medication_prescription: prescription,
                                                       status: :administered, reason: nil)

    expect(administration).to be_valid
  end
end
