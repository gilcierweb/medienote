# == Schema Information
#
# Table name: medication_administrations
#
#  id                         :bigint           not null, primary key
#  administered_at            :datetime         not null
#  client_uuid                :uuid             not null
#  reason                     :text
#  scheduled_at               :datetime         not null
#  second_checked_at          :datetime
#  status                     :integer          not null
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  administered_by_id         :bigint           not null
#  medication_prescription_id :bigint           not null
#  second_check_by_id         :bigint
#
# Indexes
#
#  index_medication_administrations_on_administered_by_id     (administered_by_id)
#  index_medication_administrations_on_client_uuid            (client_uuid) UNIQUE
#  index_medication_administrations_on_prescription_and_time  (medication_prescription_id,scheduled_at) UNIQUE
#  index_medication_administrations_on_second_check_by_id     (second_check_by_id)
#
# Foreign Keys
#
#  fk_rails_...  (administered_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (medication_prescription_id => medication_prescriptions.id) ON DELETE => restrict
#  fk_rails_...  (second_check_by_id => users.id) ON DELETE => restrict
#
class MedicationAdministration < ApplicationRecord
  include ClientIdentifiable

  LATE_WINDOW = 60.minutes

  belongs_to :medication_prescription
  belongs_to :administered_by, class_name: "User"
  belongs_to :second_check_by, class_name: "User", optional: true

  enum :status, { administered: 0, refused: 1, omitted: 2, held: 3 }, validate: true

  audited

  validates :scheduled_at, :administered_at, presence: true
  validates :scheduled_at, uniqueness: { scope: :medication_prescription_id }
  validates :reason, presence: true, if: :reason_required?
  validates :second_checked_at, presence: true, if: :second_check_by_id?
  validate :allergy_conflict_documented
  validate :second_checker_differs_from_administrator

  scope :monthly_for, lambda { |resident, month|
    where(medication_prescription_id: resident.medication_prescriptions.select(:id),
          scheduled_at: month.all_month)
      .includes(:administered_by, :medication_prescription)
      .order(:scheduled_at)
  }

  def second_checked?
    second_check_by_id.present?
  end

  def late?
    return false if scheduled_at.blank? || administered_at.blank?

    administered_at > scheduled_at + LATE_WINDOW
  end

  private

  # A dose is only registered as given without a reason when it is not an SOS
  # dose; SOS always needs the clinical justification of the moment.
  def reason_required?
    !administered? || medication_prescription&.as_needed?
  end

  def second_checker_differs_from_administrator
    return if second_check_by.blank? || administered_by.blank? || second_check_by != administered_by

    errors.add(:second_check_by, :must_differ)
  end

  # Simple name match against the registered allergies: it cannot know cross
  # reactivity, so any match demands a documented justification.
  def allergy_conflict_documented
    return unless administered?
    return if reason.present?

    prescription = medication_prescription
    conflict = prescription&.resident&.allergies&.detect do |allergy|
      prescription.name.to_s.downcase.include?(allergy.substance.to_s.downcase)
    end

    errors.add(:reason, :allergy_conflict, substance: conflict.substance) if conflict
  end
end
