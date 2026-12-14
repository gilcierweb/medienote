class DashboardController < AuthenticatedController
  RECENT_LIMIT = 5

  before_action :redirect_family_member

  def index
    @active_residents = Resident.active
    @active_residents_count = @active_residents.count

    @current_shift = current_shift
    @today_records = DailyRecord.where(recorded_on: Date.current, shift: @current_shift, resident_id: @active_residents)
    @today_completed_count = @today_records.completed.count
    @today_draft_count = @today_records.draft.count
    @today_progress = @active_residents_count.zero? ? 0 : (@today_completed_count * 100.0 / @active_residents_count).round

    @today_pending_residents = @active_residents.where.not(id: @today_records.select(:resident_id)).order(:full_name, :id)
    @today_pending_count = @today_pending_residents.count
    @today_pending_preview = @today_pending_residents.limit(RECENT_LIMIT).to_a
    @today_pending_remaining = @today_pending_count - @today_pending_preview.size

    @incidents_last_7_days_count = DailyRecordIncident.where(occurred_at: 7.days.ago..).count
    @recent_incidents = DailyRecordIncident.includes(daily_record: :resident).order(occurred_at: :desc).limit(RECENT_LIMIT)
    @recent_records = DailyRecord.includes(:resident, author: :profile).order(created_at: :desc).limit(RECENT_LIMIT)
    @active_devices_count = Device.accessible_by(current_ability).active.count

    @overdue_data_subject_requests =
      if can?(:read, DataSubjectRequest)
        DataSubjectRequest.overdue.includes(:resident).order(:received_at)
      else
        DataSubjectRequest.none
      end
  end

  private

  # The dashboard aggregates every resident; family accounts see only their area.
  def redirect_family_member
    return unless current_user.has_role?(:family) && !current_user.staff?

    redirect_to family_residents_path
  end
end
