class DataRetentionCleanupJob < ApplicationJob
  queue_as :maintenance

  # Retention comes from configuration, not from hardcoded legal guesses:
  # an unset value means keep the data.
  def perform(access_logs_days: ENV.fetch("DATA_RETENTION_ACCESS_LOGS_DAYS", nil),
              report_exports_days: ENV.fetch("DATA_RETENTION_REPORT_EXPORTS_DAYS", nil),
              audits_days: ENV.fetch("DATA_RETENTION_AUDITS_DAYS", nil))
    purged = {
      access_logs: purge_access_logs(access_logs_days),
      report_exports: purge_report_exports(report_exports_days),
      audits: purge_audits(audits_days)
    }

    # Evidence of the purge for the privacy trail; never logs record content.
    Rails.logger.info("Data retention cleanup: #{purged.map { |key, count| "#{key}=#{count}" }.join(' ')}")
  end

  private

  def purge_access_logs(days)
    return 0 if days.blank?

    AccessLog.where(created_at: ..days.to_i.days.ago).delete_all
  end

  # Only finished exports are purged: a pending export is still in use.
  def purge_report_exports(days)
    return 0 if days.blank?

    purged = 0
    ReportExport.where(status: %i[completed failed], created_at: ..days.to_i.days.ago).find_each do |report_export|
      report_export.pdf.purge
      report_export.destroy!
      purged += 1
    end
    purged
  end

  def purge_audits(days)
    return 0 if days.blank?

    Audited::Audit.where(created_at: ..days.to_i.days.ago).delete_all
  end
end
