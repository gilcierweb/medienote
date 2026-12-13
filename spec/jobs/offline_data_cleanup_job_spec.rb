require 'rails_helper'

RSpec.describe OfflineDataCleanupJob do
  let(:user) { create(:user, :nurse) }
  let(:retention) { described_class::RETENTION }

  let!(:expired_device) { create(:device, user: user, expires_at: (retention + 1.day).ago) }
  let!(:revoked_device) { create(:device, user: user, revoked_at: (retention + 1.day).ago) }
  let!(:active_device) { create(:device, user: user) }
  let!(:old_receipt) { create(:offline_sync_receipt, user: user, created_at: (retention + 1.day).ago) }
  let!(:recent_receipt) { create(:offline_sync_receipt, user: user) }
  let!(:audit) do
    create(:resident).tap { |resident| resident.update!(full_name: 'Auditoria antiga') }
                 .audits.first
                 .tap { |record| record.update_column(:created_at, (retention + 1.day).ago) }
  end
  let!(:daily_record) { create(:daily_record, recorded_on: (retention + 1.day).ago.to_date) }

  def run_cleanup
    described_class.perform_now
  end

  it 'removes expired and revoked devices beyond retention' do
    expect { run_cleanup }.to change(Device, :count).by(-2)
    expect(Device.exists?(expired_device.id)).to be(false)
    expect(Device.exists?(revoked_device.id)).to be(false)
    expect(Device.exists?(active_device.id)).to be(true)
  end

  it 'removes sync receipts beyond retention' do
    expect { run_cleanup }.to change(OfflineSyncReceipt, :count).by(-1)
    expect(OfflineSyncReceipt.exists?(old_receipt.id)).to be(false)
    expect(OfflineSyncReceipt.exists?(recent_receipt.id)).to be(true)
  end

  it 'never removes audits, residents or daily records' do
    expect { run_cleanup }.not_to change(Audited::Audit, :count)
    expect { run_cleanup }.not_to change(Resident, :count)
    expect { run_cleanup }.not_to change(DailyRecord, :count)
    expect(Audited::Audit.exists?(audit.id)).to be(true)
    expect(DailyRecord.exists?(daily_record.id)).to be(true)
  end

  it 'is idempotent' do
    run_cleanup

    expect { run_cleanup }.not_to change(Device, :count)
    expect { run_cleanup }.not_to change(OfflineSyncReceipt, :count)
  end

  it 'runs on the maintenance queue' do
    expect(described_class.queue_name).to eq('maintenance')
  end

  it 'is scheduled by sidekiq-cron' do
    schedule = YAML.load_file(Rails.root.join('config/schedule.yml'))

    expect(schedule.dig('offline_data_cleanup', 'class')).to eq('OfflineDataCleanupJob')
    expect(schedule.dig('offline_data_cleanup', 'queue')).to eq('maintenance')
  end
end
