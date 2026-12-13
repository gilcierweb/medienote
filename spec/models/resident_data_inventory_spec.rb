require 'rails_helper'

RSpec.describe ResidentDataInventory do
  let(:resident) { create(:resident) }
  let(:rows) { described_class.new(resident).rows }

  it 'counts the care data of the resident' do
    record = create(:daily_record, resident: resident)
    create(:daily_record_incident, daily_record: record)
    create(:medication_prescription, resident: resident)
    create(:consent, subject: resident)

    counts = rows.index_by(&:key).transform_values(&:count)

    expect(counts).to include(daily_records: 1, incidents: 1, medication_prescriptions: 1, consents: 1)
  end

  it 'does not count data from another resident' do
    create(:daily_record, resident: create(:resident))

    expect(rows.find { |row| row.key == :daily_records }.count).to eq(0)
  end

  it 'keeps care data under legal hold' do
    expect(rows.find { |row| row.key == :daily_records }.retention).to eq(:kept)
  end

  it 'marks exports with configurable retention' do
    expect(rows.find { |row| row.key == :report_exports }.retention).to eq(:configurable)
  end
end
