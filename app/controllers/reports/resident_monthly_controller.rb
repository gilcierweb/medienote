module Reports
  class ResidentMonthlyController < AuthenticatedController
    def show
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
      authorize! :read, @resident
      log_access(@resident, "view")
      @can_export = can?(:create, ReportExport)
      @month = ReportExport.month_from_param(params[:month])
      records = @resident.daily_records
                         .where(recorded_on: @month.all_month)
                         .includes(:daily_record_incidents, :shift, author: :profile, addenda: { author: :profile })
                         .order(:recorded_on)
      @authors = monthly_authors(records)
      @shifts = Shift.active.ordered
      @daily_records = filtered(records)
      @medication_administrations = MedicationAdministration.monthly_for(@resident, @month)
    end

    private

    def monthly_authors(records)
      User.where(id: records.reorder(nil).distinct.pluck(:author_id))
          .includes(:profile)
          .sort_by { |user| user.profile&.full_name || user.email }
    end

    def filtered(records)
      records = records.where(shift_id: params[:shift_id]) if params[:shift_id].present?
      records = records.where(status: params[:status]) if DailyRecord.statuses.key?(params[:status])
      records = records.where(author_id: params[:author_id]) if params[:author_id].present?
      if params[:q].present?
        records = records.where("general_notes ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(params[:q])}%")
      end
      records
    end
  end
end
