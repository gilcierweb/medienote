require 'rails_helper'

RSpec.describe RetentionReport do
  it 'counts what each period would affect without changing anything' do
    old_log = create(:access_log, created_at: 400.days.ago, ip_address: '10.0.0.1')
    create(:access_log, created_at: 1.day.ago)
    old_export = create(:report_export, status: :completed, created_at: 400.days.ago)
    create(:report_export, status: :pending, created_at: 400.days.ago)
    audit = create(:resident).audits.sole
    audit.update_columns(created_at: 400.days.ago)

    row = described_class.new(periods: [ 365 ]).rows.sole

    expect(row.access_logs).to eq(1)
    expect(row.report_exports).to eq(1)
    expect(row.audits).to eq(1)
    expect(AccessLog.exists?(old_log.id)).to be(true)
    expect(ReportExport.exists?(old_export.id)).to be(true)
    expect(Audited::Audit.exists?(audit.id)).to be(true)
  end

  it 'ignores access logs that are already anonymized' do
    create(:access_log, created_at: 400.days.ago, ip_address: nil, user_agent: nil)

    expect(described_class.new(periods: [ 365 ]).rows.sole.access_logs).to eq(0)
  end

  it 'counts care records for the same period' do
    create(:daily_record, created_at: 400.days.ago)
    create(:daily_record, created_at: 1.day.ago)

    expect(described_class.new(periods: [ 365 ]).rows.sole.daily_records).to eq(1)
  end
end
