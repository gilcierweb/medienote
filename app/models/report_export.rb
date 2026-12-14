# == Schema Information
#
# Table name: report_exports
#
#  id              :bigint           not null, primary key
#  error_code      :string
#  month           :date             not null
#  status          :integer          default("pending"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  requested_by_id :bigint           not null
#  resident_id     :bigint           not null
#
# Indexes
#
#  index_report_exports_active_on_resident_id_and_month  (resident_id,month) UNIQUE WHERE (status = ANY (ARRAY[0, 1]))
#  index_report_exports_on_requested_by_id               (requested_by_id)
#  index_report_exports_on_resident_id                   (resident_id)
#  index_report_exports_on_resident_id_and_month         (resident_id,month)
#  index_report_exports_on_status_and_created_at         (status,created_at)
#
# Foreign Keys
#
#  fk_rails_...  (requested_by_id => users.id)
#  fk_rails_...  (resident_id => residents.id)
#
class ReportExport < ApplicationRecord
  belongs_to :resident
  belongs_to :requested_by, class_name: "User"

  has_one_attached :pdf

  enum :status, { pending: 0, processing: 1, completed: 2, failed: 3 }, validate: true

  validates :month, presence: true
  validates :month, uniqueness: { scope: :resident_id, conditions: -> { where.not(status: :failed) } },
                    unless: :failed?

  def mark_failed!(error_code)
    with_lock do
      update!(status: :failed, error_code: error_code) unless completed?
    end
  end

  def self.month_from_param(value)
    return Date.current.beginning_of_month unless value.to_s.match?(/\A\d{4}-\d{2}\z/)

    Date.strptime(value, "%Y-%m")
  rescue Date::Error
    Date.current.beginning_of_month
  end
end
