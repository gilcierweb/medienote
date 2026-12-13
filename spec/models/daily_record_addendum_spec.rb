require 'rails_helper'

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
