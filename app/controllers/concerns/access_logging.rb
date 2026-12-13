module AccessLogging
  extend ActiveSupport::Concern

  private

  # Read access to care records is part of the LGPD trail. Only the resource
  # reference is stored, never the record content.
  def log_access(resource, action)
    AccessLog.create!(user: current_user, resource: resource, action: action,
                      ip_address: request.remote_ip, user_agent: request.user_agent)
  end
end
