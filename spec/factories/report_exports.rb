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
FactoryBot.define do
  factory :report_export do
    resident
    requested_by { association :user, :manager }
    month { Date.current.beginning_of_month }
    status { :pending }
  end
end
