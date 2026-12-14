# == Schema Information
#
# Table name: medication_prescriptions
#
#  id                  :bigint           not null, primary key
#  client_uuid         :uuid             not null
#  discontinued_at     :datetime
#  discontinued_reason :text
#  dose                :string           not null
#  ends_on             :date
#  frequency           :integer          not null
#  high_alert          :boolean          default(FALSE), not null
#  name                :string           not null
#  notes               :text
#  route               :integer          not null
#  source_document     :string
#  starts_on           :date             not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  discontinued_by_id  :bigint
#  prescribed_by_id    :bigint           not null
#  resident_id         :bigint           not null
#
# Indexes
#
#  index_medication_prescriptions_on_client_uuid         (client_uuid) UNIQUE
#  index_medication_prescriptions_on_discontinued_by_id  (discontinued_by_id)
#  index_medication_prescriptions_on_prescribed_by_id    (prescribed_by_id)
#  index_medication_prescriptions_on_resident_id         (resident_id)
#
# Foreign Keys
#
#  fk_rails_...  (discontinued_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (prescribed_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
class MedicationPrescription < ApplicationRecord
  include ClientIdentifiable

  belongs_to :resident
  belongs_to :prescribed_by, class_name: "User"
  belongs_to :discontinued_by, class_name: "User", optional: true

  has_many :schedules, class_name: "MedicationSchedule", dependent: :restrict_with_error,
                      inverse_of: :medication_prescription
  has_many :administrations, class_name: "MedicationAdministration", dependent: :restrict_with_error,
                            inverse_of: :medication_prescription
  accepts_nested_attributes_for :schedules, reject_if: :all_blank

  enum :route, { oral: 0, topical: 1, ocular: 2, nasal: 3, inhaled: 4,
                 subcutaneous: 5, intramuscular: 6, intravenous: 7, rectal: 8 }, validate: true
  enum :frequency, { scheduled: 0, as_needed: 1, once: 2 }, validate: true

  audited

  normalizes :name, :dose, with: ->(value) { value.strip }

  validates :name, :dose, :starts_on, presence: true
  validates :source_document, presence: true, on: :create
  validates :source_document, length: { maximum: 255 }, allow_blank: true
  validates :notes, length: { maximum: 10_000 }, allow_blank: true
  validates :discontinued_reason, presence: true, if: :discontinued_at?
  validates :discontinued_by, presence: true, if: :discontinued_at?
  validate :ends_on_after_starts_on
  validate :schedules_required_unless_as_needed

  scope :active, -> { where(discontinued_at: nil) }

  def active?
    discontinued_at.nil?
  end

  private

  def ends_on_after_starts_on
    return if ends_on.blank? || starts_on.blank? || ends_on >= starts_on

    errors.add(:ends_on, :before_start)
  end

  def schedules_required_unless_as_needed
    return if as_needed? || schedules.any?

    errors.add(:schedules, :blank)
  end
end
