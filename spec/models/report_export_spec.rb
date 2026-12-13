require 'rails_helper'

# == Schema Information
#
# Table name: report_exports
#
#  id              :bigint           not null, primary key
#  error_code      :string
#  month           :date             not null
#  status          :integer          default("pending"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  requested_by_id :bigint           not null
#  resident_id     :bigint           not null
#
# Indexes
#
#  index_report_exports_on_requested_by_id        (requested_by_id)
#  index_report_exports_on_resident_id            (resident_id)
#  index_report_exports_on_resident_id_and_month  (resident_id,month)
#  index_report_exports_on_status_and_created_at  (status,created_at)
#
# Foreign Keys
#
#  fk_rails_...  (requested_by_id => users.id)
#  fk_rails_...  (resident_id => residents.id)
#
RSpec.describe ReportExport, type: :model do
  subject(:report_export) { build(:report_export) }

  it { is_expected.to belong_to(:resident) }
  it { is_expected.to belong_to(:requested_by).class_name('User') }
  it { is_expected.to have_one_attached(:pdf) }
  it { is_expected.to validate_presence_of(:month) }

  it 'starts pending by default' do
    expect(ReportExport.new).to be_pending
  end

  it 'accepts the documented statuses' do
    expect(described_class.statuses.keys).to eq(%w[pending processing completed failed])
  end

  it 'rejects an unknown status' do
    report_export.status = 'unknown'

    expect(report_export).not_to be_valid
    expect(report_export.errors[:status]).to be_present
  end

  describe '#mark_failed!' do
    it 'marks a pending export as failed with the error code' do
      report_export.save!

      report_export.mark_failed!('queue_unavailable')

      expect(report_export.reload).to be_failed
      expect(report_export.error_code).to eq('queue_unavailable')
    end

    it 'keeps a completed export completed' do
      report_export.save!
      report_export.update!(status: :completed, error_code: nil)

      report_export.mark_failed!('chrome_unavailable')

      expect(report_export.reload).to be_completed
      expect(report_export.error_code).to be_nil
    end
  end

  describe '.month_from_param' do
    it 'parses a valid month' do
      expect(described_class.month_from_param('2026-11')).to eq(Date.new(2026, 11, 1))
    end

    it 'falls back to the current month for an invalid value' do
      expect(described_class.month_from_param('2026-13')).to eq(Date.current.beginning_of_month)
      expect(described_class.month_from_param('invalido')).to eq(Date.current.beginning_of_month)
      expect(described_class.month_from_param(nil)).to eq(Date.current.beginning_of_month)
    end
  end
end
