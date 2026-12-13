class DataRetentionCleanupJob < ApplicationJob
  queue_as :maintenance

  # Retention comes from configuration, not from hardcoded legal guesses:
  # an unset value means keep the data.
  def perform(access_logs_days: ENV.fetch("DATA_RETENTION_ACCESS_LOGS_DAYS", nil),
              report_exports_days: ENV.fetch("DATA_RETENTION_REPORT_EXPORTS_DAYS", nil))
    purge_access_logs(access_logs_days)
    purge_report_exports(report_exports_days)
  end

  private

  def purge_access_logs(days)
    return if days.blank?

    AccessLog.where(created_at: ..days.to_i.days.ago).delete_all
  end

  # Only finished exports are purged: a pending export is still in use.
  def purge_report_exports(days)
    return if days.blank?

    ReportExport.where(status: %i[completed failed], created_at: ..days.to_i.days.ago).find_each do |report_export|
      report_export.pdf.purge
      report_export.destroy!
    end
  end
end
