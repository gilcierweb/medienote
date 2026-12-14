require 'rails_helper'

RSpec.describe MedicationAgenda do
  let(:resident) { create(:resident) }
  let(:prescription) { create(:medication_prescription, resident: resident) }
  let(:now) { Time.zone.parse('2026-12-13 10:00') }

  before do
    travel_to now
    prescription.schedules.first.update!(time_of_day: Time.zone.parse('09:00'))
  end

  after { travel_back }

  it 'returns the next dose of the day' do
    prescription.schedules.create!(time_of_day: Time.zone.parse('11:00'))

    expect(described_class.new(resident).next_dose.first).to eq(Time.zone.parse('2026-12-13 11:00'))
  end

  it 'rolls to tomorrow after the last dose' do
    expect(described_class.new(resident).next_dose.first).to eq(Time.zone.parse('2026-12-14 09:00'))
  end

  it 'counts overdue doses without an administration' do
    expect(described_class.new(resident).overdue_count).to eq(1)
  end

  it 'does not count administered doses as overdue' do
    create(:medication_administration, medication_prescription: prescription,
                                       scheduled_at: Time.zone.parse('2026-12-13 09:00'),
                                       administered_at: Time.zone.parse('2026-12-13 09:05'))

    expect(described_class.new(resident).overdue_count).to eq(0)
  end

  it 'ignores discontinued prescriptions' do
    prescription.update!(discontinued_at: Time.current, discontinued_reason: 'Mudança de conduta',
                         discontinued_by: create(:user, :manager))

    expect(described_class.new(resident).overdue_count).to eq(0)
    expect(described_class.new(resident).next_dose).to be_nil
  end

  it 'has no next dose without schedules' do
    prescription.schedules.destroy_all

    expect(described_class.new(resident).next_dose).to be_nil
  end
end
