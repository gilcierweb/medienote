require 'rails_helper'

RSpec.describe DataRetentionCleanupJob do
  it 'deletes access logs older than the configured retention' do
    old = create(:access_log, created_at: 31.days.ago)
    recent = create(:access_log, created_at: 29.days.ago)

    described_class.perform_now(access_logs_days: 30)

    expect(AccessLog.exists?(old.id)).to be(false)
    expect(AccessLog.exists?(recent.id)).to be(true)
  end

  it 'keeps access logs when no retention is configured' do
    log = create(:access_log, created_at: 10.years.ago)

    described_class.perform_now

    expect(AccessLog.exists?(log.id)).to be(true)
  end

  it 'deletes finished exports older than the configured retention with their PDF' do
    old = create(:report_export, status: :completed, created_at: 31.days.ago)
    old.pdf.attach(io: StringIO.new('%PDF-1.4'), filename: 'relatorio.pdf', content_type: 'application/pdf')
    recent = create(:report_export, status: :completed, created_at: 29.days.ago)
    pending = create(:report_export, status: :pending, created_at: 31.days.ago)
    blob_id = old.pdf.blob.id

    described_class.perform_now(report_exports_days: 30)

    expect(ReportExport.exists?(old.id)).to be(false)
    expect(ActiveStorage::Blob.exists?(blob_id)).to be(false)
    expect(ReportExport.exists?(recent.id)).to be(true)
    expect(ReportExport.exists?(pending.id)).to be(true)
  end

  it 'keeps exports when no retention is configured' do
    export = create(:report_export, status: :completed, created_at: 10.years.ago)

    described_class.perform_now

    expect(ReportExport.exists?(export.id)).to be(true)
  end
end
