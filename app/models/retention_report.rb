# Read-only projection of what DataRetentionCleanupJob would anonymize or
# purge for a given retention period. It never writes: it exists so the
# institution can size a legal retention decision with real counts.
class RetentionReport
  DEFAULT_PERIODS = [ 90, 180, 365, 730, 1825 ].freeze

  Row = Struct.new(:days, :access_logs, :report_exports, :audits, :daily_records, keyword_init: true)

  attr_reader :periods, :now

  def initialize(periods: DEFAULT_PERIODS, now: Time.current)
    @periods = periods
    @now = now
  end

  def rows
    periods.map do |days|
      cutoff = now - days.days
      Row.new(
        days: days,
        access_logs: AccessLog.where(created_at: ..cutoff).where.not(ip_address: nil).count,
        report_exports: ReportExport.where(status: %i[completed failed], created_at: ..cutoff).count,
        audits: Audited::Audit.where(created_at: ..cutoff).count,
        daily_records: DailyRecord.where(created_at: ..cutoff).count
      )
    end
  end
end
