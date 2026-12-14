# == Schema Information
#
# Table name: family_members
#
#  id               :bigint           not null, primary key
#  authorized_at    :datetime         not null
#  relationship     :integer          not null
#  revoked_at       :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  authorized_by_id :bigint           not null
#  resident_id      :bigint           not null
#  user_id          :bigint           not null
#
# Indexes
#
#  index_family_members_on_active_resident_and_user  (resident_id,user_id) UNIQUE WHERE (revoked_at IS NULL)
#  index_family_members_on_authorized_by_id          (authorized_by_id)
#  index_family_members_on_resident_id               (resident_id)
#  index_family_members_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (authorized_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :family_member do
    resident
    user { association :user, :family }
    authorized_by { association :user, :manager }
    relationship { :child }
    authorized_at { Time.current }
  end
end
