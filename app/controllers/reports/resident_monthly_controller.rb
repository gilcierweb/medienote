module Reports
  class ResidentMonthlyController < ApplicationController
    before_action :authenticate_user!

    def show
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
      authorize! :read, @resident
      @month = requested_month
      @daily_records = @resident.daily_records
                               .where(recorded_on: @month.all_month)
                               .includes(:author, :daily_record_incidents)
                               .order(:recorded_on)
    end

    private

    def requested_month
      return Date.current.beginning_of_month unless params[:month].to_s.match?(/\A\d{4}-\d{2}\z/)

      Date.strptime(params[:month], "%Y-%m")
    rescue Date::Error
      Date.current.beginning_of_month
    end
  end
end
