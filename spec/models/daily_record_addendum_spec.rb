require 'rails_helper'

# == Schema Information
#
# Table name: daily_record_addenda
#
#  id              :bigint           not null, primary key
#  content         :text             not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  author_id       :bigint           not null
#  daily_record_id :bigint           not null
#
# Indexes
#
#  index_daily_record_addenda_on_author_id        (author_id)
#  index_daily_record_addenda_on_daily_record_id  (daily_record_id)
#
# Foreign Keys
#
#  fk_rails_...  (author_id => users.id) ON DELETE => restrict
#  fk_rails_...  (daily_record_id => daily_records.id) ON DELETE => restrict
#
RSpec.describe DailyRecordAddendum do
  it 'is valid with content on a completed record' do
    expect(build(:daily_record_addendum)).to be_valid
  end

  it 'requires content' do
    expect(build(:daily_record_addendum, content: nil)).to be_invalid
  end

  it 'limits the content length' do
    expect(build(:daily_record_addendum, content: 'a' * 10_001)).to be_invalid
  end

  it 'is only allowed on a completed record' do
    addendum = build(:daily_record_addendum, daily_record: create(:daily_record))

    expect(addendum).to be_invalid
    expect(addendum.errors[:daily_record]).to be_present
  end
end
