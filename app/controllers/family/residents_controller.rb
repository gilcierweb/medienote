module Family
  class ResidentsController < AuthenticatedController
    before_action :require_family_role

    def index
      @family_members = accessible_family_members
    end

    def show
      resident = Resident.find_by!(public_uuid: params[:id])
      @family_member = accessible_family_members.find { |link| link.resident_id == resident.id }
      raise ActiveRecord::RecordNotFound if @family_member.nil?

      log_access(resident, "view")
      @summary = FamilySummary.new(resident)
    end

    private

    def require_family_role
      return if current_user.has_role?(:family)

      redirect_to root_path, alert: t("family.access_denied")
    end

    # The link is only the door: the family role and the active consent are
    # checked again on every request.
    def accessible_family_members
      @accessible_family_members ||= current_user.family_members.active
                                             .includes(resident: :consents)
                                             .select(&:accessible?)
    end
  end
end
