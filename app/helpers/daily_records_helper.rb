module DailyRecordsHelper
  STATUS_BADGE_CLASSES = {
    "draft" => "badge-warning",
    "completed" => "badge-success"
  }.freeze

  SEVERITY_BADGE_CLASSES = {
    "low" => "badge-info",
    "medium" => "badge-warning",
    "high" => "badge-error"
  }.freeze

  def daily_record_status_badge_class(record)
    STATUS_BADGE_CLASSES.fetch(record.status, "badge-neutral")
  end

  def incident_severity_badge_class(incident)
    SEVERITY_BADGE_CLASSES.fetch(incident.severity, "badge-neutral")
  end
end
