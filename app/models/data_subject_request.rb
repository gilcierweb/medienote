# == Schema Information
#
# Table name: data_subject_requests
#
#  id               :bigint           not null, primary key
#  kind             :integer          not null
#  received_at      :datetime         not null
#  responded_at     :datetime
#  response_summary :text
#  status           :integer          default("received"), not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  handled_by_id    :bigint
#  resident_id      :bigint           not null
#
# Indexes
#
#  index_data_subject_requests_on_handled_by_id           (handled_by_id)
#  index_data_subject_requests_on_resident_id             (resident_id)
#  index_data_subject_requests_on_status_and_received_at  (status,received_at)
#
# Foreign Keys
#
#  fk_rails_...  (handled_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
class DataSubjectRequest < ApplicationRecord
  belongs_to :resident
  belongs_to :handled_by, class_name: "User", optional: true

  enum :kind, { access: 0, correction: 1, portability: 2, deletion: 3, information: 4 }, validate: true
  enum :status, { received: 0, in_review: 1, fulfilled: 2, denied: 3 }, validate: true

  audited

  normalizes :response_summary, with: ->(summary) { summary.strip.presence }

  validates :received_at, presence: true
  validates :responded_at, :response_summary, :handled_by, presence: true, if: :closed?
  validate :response_after_receipt

  scope :awaiting_response, -> { where(status: %i[received in_review]) }

  # The legal deadline is a policy decision: it comes from configuration and
  # stays unset until the institution defines it.
  def self.deadline_days
    ENV.fetch("DATA_SUBJECT_REQUEST_DEADLINE_DAYS", nil)&.to_i
  end

  scope :overdue, lambda { |now = Time.current|
    days = deadline_days
    days ? awaiting_response.where(received_at: ..(now - days.days)) : none
  }

  def closed?
    fulfilled? || denied?
  end

  private

  def response_after_receipt
    return if received_at.blank? || responded_at.blank? || responded_at >= received_at

    errors.add(:responded_at, :before_received_at)
  end
end
