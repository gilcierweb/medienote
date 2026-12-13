require 'rails_helper'

# == Schema Information
#
# Table name: shifts
#
#  id         :bigint           not null, primary key
#  active     :boolean          default(TRUE), not null
#  name       :string           not null
#  position   :integer          default(0), not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_shifts_on_name  (name) UNIQUE
#
RSpec.describe Shift do
  it 'requires a name' do
    expect(build(:shift, name: nil)).to be_invalid
  end

  it 'requires a unique name' do
    create(:shift, name: 'Manhã')

    expect(build(:shift, name: 'Manhã')).to be_invalid
  end

  it 'lists only active shifts ordered by position' do
    night = create(:shift, name: 'Noite', position: 2)
    morning = create(:shift, name: 'Manhã', position: 0)
    create(:shift, name: 'Madrugada', position: 3, active: false)

    expect(described_class.active.ordered).to eq([ morning, night ])
  end
end
