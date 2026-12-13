module Reports
  class ResidentMonthlyController < ApplicationController
    before_action :authenticate_user!

    def show
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
      authorize! :read, @resident
      @can_export = can?(:create, ReportExport)
      @month = ReportExport.month_from_param(params[:month])
      @daily_records = @resident.daily_records
                               .where(recorded_on: @month.all_month)
                               .includes(:author, :daily_record_incidents)
                               .order(:recorded_on)
    end
  end
end
