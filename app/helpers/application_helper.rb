module ApplicationHelper
  def enum_label(record, attribute)
    value = record.public_send(attribute)
    return if value.blank?

    t("activerecord.enums.#{record.model_name.i18n_key}.#{attribute}.#{value}")
  end
end
