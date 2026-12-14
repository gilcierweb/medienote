require 'rails_helper'

RSpec.describe FamilySummary do
  let(:resident) { create(:resident) }
  let(:shift) { create(:shift) }
  let(:author) { create(:user, :nurse) }
  let(:date) { Date.current }

  def completed_record(recorded_on: date, **attributes)
    create(:daily_record, :completed, resident: resident, shift: shift, author: author,
                                      recorded_on: recorded_on, **attributes)
  end

  it 'counts only completed rounds of the day' do
    completed_record(diaper_count: 2)
    create(:daily_record, resident: resident, shift: create(:shift), author: author, recorded_on: date)
    completed_record(recorded_on: date - 1)

    summary = described_class.new(resident, dates: date..date)

    expect(summary.rounds_count).to eq(1)
    expect(summary.diaper_count).to eq(2)
  end

  it 'counts medications by status for the day' do
    prescription = create(:medication_prescription, resident: resident)
    create(:medication_administration, medication_prescription: prescription, status: :administered,
                                       scheduled_at: date.beginning_of_day + 8.hours)
    create(:medication_administration, medication_prescription: prescription, status: :refused,
                                       reason: 'Recusou a dose',
                                       scheduled_at: date.beginning_of_day + 9.hours)
    create(:medication_administration, medication_prescription: prescription, status: :administered,
                                       scheduled_at: (date - 1).beginning_of_day + 8.hours)

    summary = described_class.new(resident, dates: date..date)

    expect(summary.administered_medications_count).to eq(1)
    expect(summary.refused_medications_count).to eq(1)
  end

  it 'counts only low incidents of the day' do
    record = completed_record
    create(:daily_record_incident, daily_record: record, severity: :low)
    create(:daily_record_incident, daily_record: record, severity: :high)
    create(:daily_record_incident, daily_record: completed_record(recorded_on: date - 1), severity: :low)

    expect(described_class.new(resident, dates: date..date).low_incidents_count).to eq(1)
  end
end
