require 'rails_helper'

# == Schema Information
#
# Table name: resident_allergies
#
#  id          :bigint           not null, primary key
#  reaction    :text
#  severity    :integer          not null
#  substance   :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  resident_id :bigint           not null
#
# Indexes
#
#  index_resident_allergies_on_resident_id_and_lower_substance  (resident_id, lower((substance)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
RSpec.describe ResidentAllergy, type: :model do
  subject(:allergy) { build(:resident_allergy, resident: resident) }

  let(:resident) { create(:resident) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:resident) }
  it { is_expected.to validate_presence_of(:substance) }

  it 'maps severities to smallint values' do
    expect(allergy).to define_enum_for(:severity)
      .with_values(mild: 0, moderate: 1, severe: 2)
      .backed_by_column_of_type(:integer)
  end

  it 'rejects an unknown severity' do
    allergy.severity = 'unknown'

    expect(allergy).not_to be_valid
    expect(allergy.errors[:severity]).to be_present
  end

  it 'rejects the same substance twice for one resident, ignoring case' do
    create(:resident_allergy, resident: resident, substance: 'Penicilina')
    allergy.substance = 'penicilina'

    expect(allergy).not_to be_valid
    expect(allergy.errors[:substance]).to be_present
  end

  it 'allows the same substance for another resident' do
    create(:resident_allergy, substance: 'Penicilina')

    expect(allergy).to be_valid
  end

  it 'enforces case-insensitive uniqueness in the database' do
    create(:resident_allergy, resident: resident, substance: 'Penicilina')

    expect do
      described_class.connection.execute(
        "INSERT INTO resident_allergies (resident_id, substance, severity, created_at, updated_at) " \
        "VALUES (#{resident.id}, 'penicilina', 0, NOW(), NOW())"
      )
    end.to raise_error(ActiveRecord::StatementInvalid)
  end

  it 'strips the substance' do
    allergy.substance = '  Dipirona  '

    expect(allergy).to be_valid
    expect(allergy.substance).to eq('Dipirona')
  end
end
