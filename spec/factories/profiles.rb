# == Schema Information
#
# Table name: profiles
#
#  id         :bigint           not null, primary key
#  full_name  :string           not null
#  phone      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  user_id    :bigint           not null
#
# Indexes
#
#  index_profiles_on_user_id  (user_id) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :profile do
    user
    full_name { 'Synthetic User' }
    phone { '11999990000' }
  end
end
