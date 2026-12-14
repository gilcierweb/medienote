class AccessLogsController < AuthenticatedController
  include Pagy::Method

  def index
    authorize! :read, AccessLog
    @users = User.order(:email)
    @resource_types = AccessLog.distinct.order(:resource_type).pluck(:resource_type)
    @filtered_logs = filtered_logs.includes(:user, :resource)

    respond_to do |format|
      format.html { @pagy, @access_logs = pagy(:offset, @filtered_logs.recent_first, limit: 20) }
      format.csv do
        send_data AccessLogCsv.new(@filtered_logs).to_csv,
                  filename: "acessos-#{Date.current.iso8601}.csv", type: "text/csv"
      end
    end
  end

  private

  def filtered_logs
    logs = AccessLog.all
    logs = logs.where(user_id: params[:user_id]) if params[:user_id].present?
    logs = logs.where(resource_type: params[:resource_type]) if params[:resource_type].present?
    logs = logs.where(created_at: date_param(:from).beginning_of_day..) if date_param(:from)
    logs = logs.where(created_at: ..date_param(:to).end_of_day) if date_param(:to)
    logs
  end

  def date_param(key)
    Date.parse(params[key]) if params[key].present?
  rescue Date::Error
    nil
  end
end
