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
FactoryBot.define do
  factory :data_subject_request do
    resident
    kind { :access }
    received_at { Time.current }

    trait :closed do
      status { :fulfilled }
      responded_at { Time.current }
      response_summary { 'Pedido atendido com exportação dos dados.' }
      handled_by { association :user, :manager }
    end
  end
end
