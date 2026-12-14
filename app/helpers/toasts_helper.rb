module ToastsHelper
  TOAST_VARIANTS = {
    "notice" => { classes: "alert-success", icon: "icon-[tabler--circle-check]" },
    "success" => { classes: "alert-success", icon: "icon-[tabler--circle-check]" },
    "alert" => { classes: "alert-error", icon: "icon-[tabler--circle-x]" },
    "error" => { classes: "alert-error", icon: "icon-[tabler--circle-x]" },
    "info" => { classes: "alert-info", icon: "icon-[tabler--info-circle]" }
  }.freeze

  def toast_variant(type)
    TOAST_VARIANTS.fetch(type.to_s) do
      raise ArgumentError, "Unknown toast type: #{type.inspect}"
    end
  end

  def render_toast(type, message)
    render partial: "shared/toast", locals: { type: type, message: message }
  end

  # Only string messages for known types become toasts. Devise puts flags
  # such as `timedout: true` in the flash next to the real `alert` message;
  # those must never break the page (the inline flash shows every entry).
  def toast_messages
    flash.select { |type, message| message.is_a?(String) && TOAST_VARIANTS.key?(type.to_s) }
  end
end
