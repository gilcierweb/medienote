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
end
