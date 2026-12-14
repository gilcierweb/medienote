module ApplicationHelper
  ROLE_BADGE_CLASSES = {
    "admin" => "badge-error",
    "manager" => "badge-warning",
    "nurse" => "badge-success",
    "caregiver" => "badge-info",
    "family" => "badge-neutral"
  }.freeze

  def enum_label(record, attribute)
    value = record.public_send(attribute)
    return if value.blank?

    t("activerecord.enums.#{record.model_name.i18n_key}.#{attribute}.#{value}")
  end

  def flash_class_flyonui(level)
    classes = Hash.new
    case level
    when "info" then
      classes = { class: "alert alert-info", icon: "icon-[tabler--info-circle]" }
    when "notice", "success" then
      classes = { class: "alert alert-success", icon: "icon-[tabler--circle-check]" }
    when "error" then
      classes = { class: "alert alert-error alert-danger", icon: "icon-[tabler--circle-x]" }
    when "alert" then
      classes = { class: "alert alert-warning", icon: "icon-[tabler--alert-triangle]" }
    end
  end

  def format_date_pt_br(date)
    date.strftime("%d/%m/%Y") if date.present?
  end

  def format_datetime_pt_br(datetime)
    datetime.strftime("%d/%m/%Y %H:%M") if datetime.present?
  end

  # The institution's DPO publishes the channel; without it nothing is shown.
  def dpo_email
    ENV["DPO_EMAIL"].presence
  end

  def dpo_phone
    ENV["DPO_PHONE"].presence
  end

  def dpo_hours
    ENV["DPO_HOURS"].presence
  end

  def role_badge_class(role_name)
    ROLE_BADGE_CLASSES.fetch(role_name.to_s, "badge-primary")
  end

  # Translated model name with a readable fallback for models without locale.
  def translated_model_name(model)
    klass = model.is_a?(String) ? model.safe_constantize : model
    return model.to_s if klass.nil?

    klass = klass.class unless klass.is_a?(Class)
    t("activerecord.models.#{klass.model_name.i18n_key}", default: klass.name.underscore.humanize)
  end
end
