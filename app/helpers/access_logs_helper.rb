module AccessLogsHelper
  def access_log_resource(log)
    resource = log.resource
    return "#{log.resource_type} ##{log.resource_id}" if resource.nil?

    case resource
    when Resident
      link_to resource.full_name, resident_path(resource), class: "link"
    when DailyRecord
      link_to "#{translated_model_name(DailyRecord)} · #{l(resource.recorded_on, format: :default)}",
              daily_record_path(resource), class: "link"
    else
      "#{translated_model_name(resource)} ##{resource.id}"
    end
  end
end
