# Minimal CSV writer for access logs: the csv gem is not part of the bundle.
class AccessLogCsv
  HEADERS = %w[data usuario recurso acao ip].freeze

  def initialize(logs)
    @logs = logs
  end

  def to_csv
    lines = [ HEADERS.join(",") ]
    @logs.includes(:user, :resource).find_each do |log|
      lines << [ log.created_at.iso8601, log.user.email, resource_label(log), log.action, log.ip_address ]
               .map { |value| self.class.escape(value) }.join(",")
    end
    "#{lines.join("\n")}\n"
  end

  def self.escape(value)
    text = value.to_s
    text.match?(/[",\n]/) ? "\"#{text.gsub('"', '""')}\"" : text
  end

  private

  def resource_label(log)
    resource = log.resource
    return "#{log.resource_type} ##{log.resource_id}" if resource.nil?
    return resource.full_name if resource.is_a?(Resident)
    return "#{I18n.t('activerecord.models.daily_record', default: 'Ronda')} · #{resource.recorded_on}" if resource.is_a?(DailyRecord)

    "#{resource.model_name.human} ##{resource.id}"
  end
end
