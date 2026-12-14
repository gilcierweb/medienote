module AuditsHelper
  ACTION_BADGE_CLASSES = {
    "create" => "badge-success",
    "update" => "badge-info",
    "destroy" => "badge-error"
  }.freeze

  def audit_action_badge_class(audit)
    ACTION_BADGE_CLASSES.fetch(audit.action, "badge-neutral")
  end

  def audit_action_label(audit)
    t("audits.actions.#{audit.action}", default: audit.action.humanize)
  end

  def audit_auditable_label(audit)
    record = audit.auditable
    return "#{translated_model_name(audit.auditable_type)} ##{audit.auditable_id}" if record.nil?

    case record
    when Resident
      link_to record.full_name, resident_path(record), class: "link"
    when DailyRecord
      link_to "#{translated_model_name(DailyRecord)} · #{l(record.recorded_on, format: :default)}",
              daily_record_path(record), class: "link"
    else
      "#{translated_model_name(record)} ##{record.id}"
    end
  rescue StandardError
    "#{translated_model_name(audit.auditable_type)} ##{audit.auditable_id}"
  end

  def audit_attribute_label(audit, attribute)
    klass = audit.auditable_type.safe_constantize
    klass ? klass.human_attribute_name(attribute) : attribute.humanize
  end
end
