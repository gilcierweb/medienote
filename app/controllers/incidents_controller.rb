class IncidentsController < AuthenticatedController
  include Pagy::Method

  def index
    authorize! :read, DailyRecordIncident
    @pagy, @incidents = pagy(:offset, DailyRecordIncident.includes(daily_record: :resident).order(occurred_at: :desc),
                             limit: 20)
  end
end
