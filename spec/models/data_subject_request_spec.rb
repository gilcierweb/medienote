require 'rails_helper'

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
RSpec.describe DataSubjectRequest do
  it 'is valid with a resident, kind and received_at' do
    expect(build(:data_subject_request)).to be_valid
  end

  it 'requires a received_at' do
    request = build(:data_subject_request, received_at: nil)

    expect(request).not_to be_valid
    expect(request.errors[:received_at]).to be_present
  end

  it 'keeps an open request without a response' do
    expect(build(:data_subject_request, status: :in_review)).to be_valid
  end

  it 'stores a blank response summary as nil' do
    request = create(:data_subject_request, response_summary: '  ')

    expect(request.reload.response_summary).to be_nil
  end

  it 'strips the response summary' do
    request = build(:data_subject_request, :closed, response_summary: '  Dados enviados ao titular.  ')

    expect(request.response_summary).to eq('Dados enviados ao titular.')
  end

  it 'requires a response summary, responded_at and handled_by when fulfilled' do
    request = build(:data_subject_request, status: :fulfilled)

    expect(request).not_to be_valid
    expect(request.errors[:response_summary]).to be_present
    expect(request.errors[:responded_at]).to be_present
    expect(request.errors[:handled_by]).to be_present
  end

  it 'requires a response summary when denied' do
    request = build(:data_subject_request, :closed, status: :denied, response_summary: nil)

    expect(request).not_to be_valid
    expect(request.errors[:response_summary]).to be_present
  end

  it 'accepts a closed request with its response' do
    expect(build(:data_subject_request, :closed)).to be_valid
  end

  it 'rejects a response before the request' do
    request = build(:data_subject_request, :closed, received_at: 1.day.ago, responded_at: 2.days.ago)

    expect(request).not_to be_valid
    expect(request.errors[:responded_at]).to be_present
  end

  describe '.overdue' do
    before { allow(described_class).to receive(:deadline_days).and_return(15) }

    it 'returns only open requests older than the deadline' do
      overdue = create(:data_subject_request, received_at: 16.days.ago)
      create(:data_subject_request, received_at: 14.days.ago)
      create(:data_subject_request, :closed, received_at: 30.days.ago)

      expect(described_class.overdue).to contain_exactly(overdue)
    end

    it 'returns nothing when no deadline is configured' do
      allow(described_class).to receive(:deadline_days).and_return(nil)
      create(:data_subject_request, received_at: 30.days.ago)

      expect(described_class.overdue).to be_empty
    end
  end
end
