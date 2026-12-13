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
class Profile < ApplicationRecord
  belongs_to :user

  audited

  validates :full_name, presence: true
  validates :user_id, uniqueness: true
end
