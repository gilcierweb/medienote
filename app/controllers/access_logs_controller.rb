class AccessLogsController < AuthenticatedController
  include Pagy::Method

  def index
    authorize! :read, AccessLog
    @pagy, @access_logs = pagy(:offset, AccessLog.includes(:user, :resource).recent_first, limit: 20)
  end
end
