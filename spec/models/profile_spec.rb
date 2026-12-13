require 'rails_helper'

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
RSpec.describe Profile, type: :model do
  subject(:profile) { build(:profile) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:user) }
  it { is_expected.to validate_presence_of(:full_name) }
  it { is_expected.to validate_uniqueness_of(:user_id) }

  it 'allows one profile per user only' do
    user = create(:user)
    create(:profile, user: user)

    expect(build(:profile, user: user)).not_to be_valid
  end

  it 'has a unique index on user_id' do
    indexes = ActiveRecord::Base.connection.indexes(:profiles)

    expect(indexes).to include(have_attributes(columns: [ 'user_id' ], unique: true))
  end
end
