module AlertsHelper
  ALERT_VARIANTS = {
    "info" => { classes: "alert alert-info", icon: "icon-[tabler--info-circle]" },
    "success" => { classes: "alert alert-success", icon: "icon-[tabler--circle-check]" },
    "warning" => { classes: "alert alert-warning", icon: "icon-[tabler--alert-triangle]" },
    "error" => { classes: "alert alert-error", icon: "icon-[tabler--circle-x]" }
  }.freeze

  def alert_variant(variant)
    ALERT_VARIANTS.fetch(variant.to_s) do
      raise ArgumentError, "Unknown alert variant: #{variant.inspect}"
    end
  end

  def render_alert(variant:, title: nil, body: nil, list: nil, icon: nil, extra_class: nil)
    render partial: "shared/alert",
             locals: { variant: variant, title: title, body: body, list: list, icon: icon, extra_class: extra_class }
  end
end
