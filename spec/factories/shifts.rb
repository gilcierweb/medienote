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
FactoryBot.define do
  factory :shift do
    sequence(:name) { |index| "Turno #{index}" }
    sequence(:position) { |index| index }
    active { true }
  end
end
