module ResidentsHelper
  STATUS_BADGE_CLASSES = {
    "active" => "badge-success",
    "inactive" => "badge-warning",
    "archived" => "badge-neutral"
  }.freeze

  def resident_status_badge_class(resident)
    STATUS_BADGE_CLASSES.fetch(resident.status, "badge-neutral")
  end

  ALLERGY_BADGE_CLASSES = {
    "mild" => "badge-neutral",
    "moderate" => "badge-warning",
    "severe" => "badge-error"
  }.freeze

  def allergy_severity_badge_class(allergy)
    ALLERGY_BADGE_CLASSES.fetch(allergy.severity, "badge-neutral")
  end
end
