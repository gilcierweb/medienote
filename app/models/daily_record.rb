# == Schema Information
#
# Table name: daily_records
#
#  id                  :bigint           not null, primary key
#  appetite_status     :integer          default("not_observed"), not null
#  client_completed_at :datetime
#  client_created_at   :datetime
#  client_uuid         :uuid             not null
#  completed_at        :datetime
#  diaper_count        :integer
#  elimination_status  :integer          default("not_observed"), not null
#  general_notes       :text
#  hydration_status    :integer          default("not_observed"), not null
#  hygiene_status      :integer          default("not_observed"), not null
#  incident_notes      :text
#  lock_version        :integer          default(0), not null
#  mood_status         :integer          default("not_observed"), not null
#  recorded_on         :date             not null
#  reopen_reason       :text
#  reopened_at         :datetime
#  sleep_status        :integer          default("not_observed"), not null
#  status              :integer          default("draft"), not null
#  synced_at           :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  author_id           :bigint           not null
#  reopened_by_id      :bigint
#  resident_id         :bigint           not null
#  shift_id            :bigint           not null
#
# Indexes
#
#  idx_on_resident_id_recorded_on_shift_id_bd1d977eb8  (resident_id,recorded_on,shift_id) UNIQUE
#  index_daily_records_on_author_id                    (author_id)
#  index_daily_records_on_client_uuid                  (client_uuid) UNIQUE
#  index_daily_records_on_reopened_by_id               (reopened_by_id)
#  index_daily_records_on_resident_id                  (resident_id)
#  index_daily_records_on_shift_id                     (shift_id)
#
# Foreign Keys
#
#  fk_rails_...  (author_id => users.id) ON DELETE => restrict
#  fk_rails_...  (reopened_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#  fk_rails_...  (shift_id => shifts.id) ON DELETE => restrict
#
class DailyRecord < ApplicationRecord
  include ClientIdentifiable

  belongs_to :resident
  belongs_to :author, class_name: "User"
  belongs_to :shift, optional: true
  belongs_to :reopened_by, class_name: "User", optional: true

  audited

  has_many :daily_record_incidents, dependent: :restrict_with_error
  has_many :addenda, -> { order(:created_at) }, class_name: "DailyRecordAddendum", dependent: :restrict_with_error,
                                                inverse_of: :daily_record
  accepts_nested_attributes_for :daily_record_incidents, allow_destroy: true, reject_if: :all_blank

  enum :status, { draft: 0, completed: 1 }, validate: true
  enum :appetite_status, { not_observed: 0, good: 1, reduced: 2, poor: 3 }, prefix: :appetite, validate: true
  enum :hydration_status, { not_observed: 0, adequate: 1, reduced: 2 }, prefix: :hydration, validate: true
  enum :hygiene_status, { not_observed: 0, performed: 1, partial: 2, not_performed: 3 }, prefix: :hygiene, validate: true
  enum :sleep_status, { not_observed: 0, restful: 1, interrupted: 2, sleepless: 3 }, prefix: :sleep, validate: true
  enum :mood_status, { not_observed: 0, calm: 1, anxious: 2, agitated: 3, sad: 4 }, prefix: :mood, validate: true
  enum :elimination_status, { not_observed: 0, normal: 1, altered: 2 }, prefix: :elimination, validate: true

  validates :recorded_on, presence: true
  # Transitional rule while records created before shifts keep a null shift_id.
  # New records always belong to a shift.
  validates :shift, presence: true, on: :create
  validates :resident_id, uniqueness: { scope: %i[recorded_on shift_id] }
  validates :general_notes, length: { maximum: 10_000 }, allow_blank: true
  validates :incident_notes, length: { maximum: 10_000 }, allow_blank: true
  validates :diaper_count,
            numericality: { only_integer: true, greater_than_or_equal_to: 0 },
            allow_nil: true
  validate :completed_at_matches_status
  validate :audit_comment_required_for_completed_changes

  def complete!
    update!(status: :completed, completed_at: Time.current)
  end

  # incident_notes is a contract field persisted on the record.
  def offline_values
    {
      status: status,
      appetite_status: appetite_status,
      hydration_status: hydration_status,
      hygiene_status: hygiene_status,
      sleep_status: sleep_status,
      mood_status: mood_status,
      elimination_status: elimination_status,
      general_notes: general_notes,
      incident_notes: incident_notes,
      diaper_count: diaper_count,
      incidents: daily_record_incidents.order(:occurred_at).map(&:offline_payload)
    }
  end

  def offline_payload
    { client_uuid: client_uuid, lock_version: lock_version, values: offline_values }
  end

  private

  def completed_at_matches_status
    if completed?
      errors.add(:completed_at, :blank) if completed_at.blank?
    elsif completed_at.present?
      errors.add(:completed_at, :present)
    end
  end

  def audit_comment_required_for_completed_changes
    return unless persisted? && completed? && changed?
    # Only require a comment when the record was already completed before this change.
    return unless status_in_database == status
    return if audit_comment.present?

    errors.add(:audit_comment, :blank)
  end
end
