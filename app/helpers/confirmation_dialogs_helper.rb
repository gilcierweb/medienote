module ConfirmationDialogsHelper
  # Renders a trigger button plus a FlyonUI modal that confirms a destructive
  # action. The modal's confirm button submits the Rails form; cancelling,
  # backdrop or Esc closes the dialog.
  def render_confirmation_dialog(url:, method: :delete, title:, message:, confirm_label:,
                                 cancel_label: t("confirmations.cancel"),
                                 trigger_class: "btn btn-error",
                                 confirm_class: "btn btn-error",
                                 cancel_class: "btn btn-soft btn-secondary",
                                 params: {},
                                 &trigger_content)
    dialog_id = "confirm-#{url.gsub(/[^a-zA-Z0-9]+/, '-')}-#{method}"

    trigger = button_tag(type: "button", name: nil, class: trigger_class,
                         aria: { haspopup: "dialog", expanded: "false", controls: dialog_id },
                         data: { overlay: "##{dialog_id}" }, &trigger_content)

    trigger + render(
      partial: "shared/confirmation_dialog",
      locals: { dialog_id: dialog_id, url: url, method: method, title: title,
                message: message, confirm_label: confirm_label, cancel_label: cancel_label,
                confirm_class: confirm_class, cancel_class: cancel_class, params: params }
    )
  end
end
