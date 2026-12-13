# == Schema Information
#
# Table name: access_logs
#
#  id            :bigint           not null, primary key
#  action        :string           not null
#  ip_address    :string
#  resource_type :string           not null
#  user_agent    :string
#  created_at    :datetime         not null
#  resource_id   :bigint
#  user_id       :bigint           not null
#
# Indexes
#
#  index_access_logs_on_created_at                     (created_at)
#  index_access_logs_on_resource_type_and_resource_id  (resource_type,resource_id)
#  index_access_logs_on_user_id                        (user_id)
#  index_access_logs_on_user_id_and_created_at         (user_id,created_at)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
class AccessLog < ApplicationRecord
  ACTIONS = %w[view download].freeze

  belongs_to :user
  belongs_to :resource, polymorphic: true, optional: true

  validates :action, presence: true, inclusion: { in: ACTIONS }

  scope :recent_first, -> { order(created_at: :desc) }
end
