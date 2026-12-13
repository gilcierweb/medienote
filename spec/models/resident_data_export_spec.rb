require 'rails_helper'

RSpec.describe ResidentDataExport do
  let(:resident) { create(:resident, full_name: 'Maria Exportação') }
  let(:data) { described_class.new(resident).as_json }

  it 'includes the resident profile' do
    expect(data[:resident]).to include(full_name: 'Maria Exportação')
  end

  it 'includes the care data of the resident' do
    record = create(:daily_record, :completed, resident: resident)
    create(:daily_record_incident, daily_record: record, description: 'Queda no corredor')
    create(:daily_record_addendum, daily_record: record, content: 'Evolução do turno')
    prescription = create(:medication_prescription, resident: resident)
    create(:medication_administration, medication_prescription: prescription)
    create(:resident_allergy, resident: resident)
    create(:consent, subject: resident)
    create(:data_subject_request, resident: resident)

    expect(data[:daily_records].size).to eq(1)
    expect(data[:daily_records].first[:incidents].first).to include(description: 'Queda no corredor')
    expect(data[:daily_records].first[:addenda].first).to include(content: 'Evolução do turno')
    expect(data[:medication_prescriptions].size).to eq(1)
    expect(data[:medication_prescriptions].first[:administrations].size).to eq(1)
    expect(data[:allergies].size).to eq(1)
    expect(data[:consents].size).to eq(1)
    expect(data[:data_subject_requests].size).to eq(1)
  end

  it 'does not include data from another resident' do
    create(:daily_record, resident: create(:resident))

    expect(data[:daily_records]).to be_empty
  end

  it 'does not expose the identity of the professionals' do
    manager = create(:user, :manager, email: 'gestor@medienote.test')
    create(:daily_record, resident: resident, author: manager)

    expect(data.to_json).not_to include('gestor@medienote.test')
  end
end
