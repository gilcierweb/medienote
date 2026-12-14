require 'rails_helper'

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
RSpec.describe AccessLog do
  it 'is valid with a user, resource and known action' do
    expect(build(:access_log)).to be_valid
  end

  it 'rejects an unknown action' do
    expect(build(:access_log, action: 'delete')).to be_invalid
  end

  it 'requires a resource because the database requires its type' do
    expect(build(:access_log, resource: nil)).to be_invalid
  end

  it 'lists the most recent first' do
    older = create(:access_log, created_at: 2.days.ago)
    newer = create(:access_log, created_at: 1.hour.ago)

    expect(described_class.recent_first).to eq([ newer, older ])
  end
end
