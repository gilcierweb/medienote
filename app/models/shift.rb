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
class Shift < ApplicationRecord
  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:position, :name) }

  validates :name, presence: true, uniqueness: true
  validates :position, presence: true, uniqueness: true
  validates :starts_at, presence: true, if: :ends_at?
  validates :ends_at, presence: true, if: :starts_at?

  def self.current(time = Time.current)
    active.ordered.find { |shift| shift.covers?(time) }
  end

  def covers?(time)
    return false if starts_at.blank? || ends_at.blank?

    seconds = time.hour * 3600 + time.min * 60 + time.sec
    start_seconds = starts_at.hour * 3600 + starts_at.min * 60
    end_seconds = ends_at.hour * 3600 + ends_at.min * 60

    if start_seconds < end_seconds
      seconds >= start_seconds && seconds < end_seconds
    else
      seconds >= start_seconds || seconds < end_seconds
    end
  end
end
