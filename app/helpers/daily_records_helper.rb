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

  # Visual severity for last-round values (text + icon, not color-only).
  VALUE_CLASSES = {
    "good" => "text-success", "adequate" => "text-success", "performed" => "text-success",
    "restful" => "text-success", "calm" => "text-success", "normal" => "text-success",
    "reduced" => "text-warning", "partial" => "text-warning", "interrupted" => "text-warning",
    "anxious" => "text-warning", "sad" => "text-warning",
    "poor" => "text-error", "not_performed" => "text-error", "sleepless" => "text-error",
    "agitated" => "text-error", "altered" => "text-error",
    "not_observed" => "text-base-content/50"
  }.freeze

  VALUE_ICONS = {
    "text-success" => "icon-[tabler--circle-check]",
    "text-warning" => "icon-[tabler--alert-triangle]",
    "text-error" => "icon-[tabler--alert-circle]"
  }.freeze

  def daily_record_status_badge_class(record)
    STATUS_BADGE_CLASSES.fetch(record.status, "badge-neutral")
  end

  def incident_severity_badge_class(incident)
    SEVERITY_BADGE_CLASSES.fetch(incident.severity, "badge-neutral")
  end

  def daily_record_value_class(record, attribute)
    VALUE_CLASSES.fetch(record.public_send(attribute).to_s, "")
  end

  def daily_record_value_icon(record, attribute)
    VALUE_ICONS[daily_record_value_class(record, attribute)]
  end
end
