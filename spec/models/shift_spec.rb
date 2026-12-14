require 'rails_helper'

# == Schema Information
#
# Table name: shifts
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  ends_at    :time
#  name       :string           not null
#  position   :integer          default(0), not null
#  starts_at  :time
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_shifts_on_name      (name) UNIQUE
#  index_shifts_on_position  (position) UNIQUE
#
RSpec.describe Shift do
  it 'requires a name' do
    expect(build(:shift, name: nil)).to be_invalid
  end

  it 'requires a unique name' do
    create(:shift, name: 'Manhã')

    expect(build(:shift, name: 'Manhã')).to be_invalid
  end

  it 'requires a unique position' do
    create(:shift, position: 0)

    expect(build(:shift, position: 0)).to be_invalid
  end

  it 'lists only active shifts ordered by position' do
    night = create(:shift, name: 'Noite', position: 2)
    morning = create(:shift, name: 'Manhã', position: 0)
    create(:shift, name: 'Madrugada', position: 3, active: false)

    expect(described_class.active.ordered).to eq([ morning, night ])
  end

  describe 'opening hours' do
    it 'requires both times or neither' do
      expect(build(:shift, starts_at: '07:00')).to be_invalid
      expect(build(:shift, starts_at: '07:00', ends_at: '13:00')).to be_valid
    end

    it 'covers a time inside a same-day window, including the start and excluding the end' do
      shift = build(:shift, starts_at: '07:00', ends_at: '13:00')

      expect(shift.covers?(Time.zone.parse('07:00'))).to be(true)
      expect(shift.covers?(Time.zone.parse('12:59'))).to be(true)
      expect(shift.covers?(Time.zone.parse('13:00'))).to be(false)
      expect(shift.covers?(Time.zone.parse('06:59'))).to be(false)
    end

    it 'covers a time inside a window that crosses midnight' do
      shift = build(:shift, starts_at: '19:00', ends_at: '01:00')

      expect(shift.covers?(Time.zone.parse('23:00'))).to be(true)
      expect(shift.covers?(Time.zone.parse('00:30'))).to be(true)
      expect(shift.covers?(Time.zone.parse('18:59'))).to be(false)
      expect(shift.covers?(Time.zone.parse('01:00'))).to be(false)
    end

    it 'does not cover anything without times' do
      expect(build(:shift).covers?(Time.current)).to be(false)
    end
  end

  describe '.current' do
    it 'returns the active shift whose window covers the time' do
      morning = create(:shift, name: 'Manhã', position: 0, starts_at: '07:00', ends_at: '13:00')
      create(:shift, name: 'Tarde', position: 1, starts_at: '13:00', ends_at: '19:00')

      expect(described_class.current(Time.zone.parse('08:00'))).to eq(morning)
    end

    it 'ignores inactive shifts' do
      create(:shift, name: 'Manhã', starts_at: '07:00', ends_at: '13:00', active: false)

      expect(described_class.current(Time.zone.parse('08:00'))).to be_nil
    end

    it 'returns nil when no window covers the time' do
      create(:shift, name: 'Manhã', starts_at: '07:00', ends_at: '13:00')

      expect(described_class.current(Time.zone.parse('20:00'))).to be_nil
    end
  end
end
