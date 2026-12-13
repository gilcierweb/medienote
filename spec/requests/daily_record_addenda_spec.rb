require 'rails_helper'

RSpec.describe 'DailyRecordAddenda', type: :request do
  let(:nurse) { create(:user, :nurse) }
  let(:completed_record) { create(:daily_record, :completed, author: nurse) }

  def create_addendum(record, content: 'Correção do registro')
    post daily_record_addendum_path(record), params: { daily_record_addendum: { content: content } }
  end

  it 'creates an addendum for a nurse on a completed record' do
    sign_in nurse

    expect { create_addendum(completed_record) }.to change(DailyRecordAddendum, :count).by(1)
    expect(response).to redirect_to(daily_record_path(completed_record))
    expect(DailyRecordAddendum.last.author).to eq(nurse)
  end

  it 'allows the caregiver author of the record' do
    caregiver = create(:user, :caregiver)
    record = create(:daily_record, :completed, author: caregiver)
    sign_in caregiver

    expect { create_addendum(record) }.to change(DailyRecordAddendum, :count).by(1)
  end

  it 'denies a caregiver who is not the author' do
    sign_in create(:user, :caregiver)

    expect { create_addendum(completed_record) }.not_to change(DailyRecordAddendum, :count)
    expect(response).to redirect_to(root_path)
  end

  it 'does not create an addendum with blank content' do
    sign_in nurse

    expect { create_addendum(completed_record, content: '') }.not_to change(DailyRecordAddendum, :count)
    expect(response).to redirect_to(daily_record_path(completed_record))
  end
end
