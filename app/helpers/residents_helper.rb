module ResidentsHelper
  STATUS_BADGE_CLASSES = {
    "active" => "badge-success",
    "inactive" => "badge-warning",
    "archived" => "badge-neutral"
  }.freeze

  def resident_status_badge_class(resident)
    STATUS_BADGE_CLASSES.fetch(resident.status, "badge-neutral")
  end
end
