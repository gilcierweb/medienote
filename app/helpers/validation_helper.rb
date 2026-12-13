module ValidationHelper
  def render_form_errors(messages)
    messages = Array(messages)
    return if messages.empty?

    render partial: "shared/form_errors", locals: { messages: messages }
  end

  def render_field_error(record, field)
    message = record.errors[field].first
    return if message.blank?

    content_tag(:span, message, class: "text-error text-xs")
  end

  def field_class(record, field, base_class)
    record.errors[field].present? ? "#{base_class} is-invalid" : base_class
  end
end
