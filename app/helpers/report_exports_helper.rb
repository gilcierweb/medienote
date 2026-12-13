module ReportExportsHelper
  STATUS_BADGE_CLASSES = {
    "pending" => "badge-warning",
    "processing" => "badge-info",
    "completed" => "badge-success",
    "failed" => "badge-error"
  }.freeze

  def report_export_status_badge_class(report_export)
    STATUS_BADGE_CLASSES.fetch(report_export.status, "badge-neutral")
  end
end
