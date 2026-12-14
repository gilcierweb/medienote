require 'rails_helper'

RSpec.describe DataRetentionCleanupJob do
  it 'anonymizes access logs older than the configured retention' do
    old = create(:access_log, created_at: 31.days.ago, ip_address: '10.0.0.1', user_agent: 'Browser')
    recent = create(:access_log, created_at: 29.days.ago)

    described_class.perform_now(access_logs_days: 30)

    old.reload
    expect(old.ip_address).to be_nil
    expect(old.user_agent).to be_nil
    expect(AccessLog.exists?(old.id)).to be(true)
    expect(recent.reload.ip_address).to be_present
  end

  it 'keeps the user and resource of an anonymized access log' do
    log = create(:access_log, created_at: 31.days.ago)

    described_class.perform_now(access_logs_days: 30)

    log.reload
    expect(log.user).to be_present
    expect(log.resource).to be_present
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

  it 'deletes audits older than the configured retention' do
    old_audit = create(:resident).audits.sole
    old_audit.update_columns(created_at: 31.days.ago)
    recent_audit = create(:resident).audits.sole

    described_class.perform_now(audits_days: 30)

    expect(Audited::Audit.exists?(old_audit.id)).to be(false)
    expect(Audited::Audit.exists?(recent_audit.id)).to be(true)
  end

  it 'keeps audits when no retention is configured' do
    audit = create(:resident).audits.sole
    audit.update_columns(created_at: 10.years.ago)

    described_class.perform_now

    expect(Audited::Audit.exists?(audit.id)).to be(true)
  end

  it 'keeps everything during a legal hold' do
    log = create(:access_log, created_at: 400.days.ago, ip_address: '10.0.0.1')
    audit = create(:resident).audits.sole
    audit.update_columns(created_at: 400.days.ago)

    described_class.perform_now(access_logs_days: 30, audits_days: 30, legal_hold: true)

    expect(log.reload.ip_address).to eq('10.0.0.1')
    expect(Audited::Audit.exists?(audit.id)).to be(true)
  end

  it 'logs how many records were purged' do
    create(:access_log, created_at: 31.days.ago)
    allow(Rails.logger).to receive(:info)

    described_class.perform_now(access_logs_days: 30)

    expect(Rails.logger).to have_received(:info).with(/access_logs=1/)
  end
end
