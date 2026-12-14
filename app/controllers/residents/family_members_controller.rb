module Residents
  class FamilyMembersController < AuthenticatedController
    before_action :set_resident

    def index
      authorize! :manage, FamilyMember
      load_index
    end

    def create
      authorize! :manage, FamilyMember
      @family_member = @resident.family_members.new(
        family_member_params.merge(authorized_by: current_user, authorized_at: Time.current)
      )

      if @family_member.save
        FamilyMemberMailer.access_granted(@family_member).deliver_later
        redirect_to resident_family_members_path(@resident), notice: t(".success")
      else
        load_index
        render :index, status: :unprocessable_content
      end
    end

    def revoke
      family_member = @resident.family_members.find(params[:id])
      authorize! :update, family_member

      if family_member.active?
        family_member.revoke!
        redirect_to resident_family_members_path(@resident), notice: t(".success"), status: :see_other
      else
        redirect_to resident_family_members_path(@resident), alert: t(".already"), status: :see_other
      end
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end

    def load_index
      links = @resident.family_members.includes(:user, :authorized_by)
      @active_family_members = links.active.order(created_at: :desc)
      @revoked_family_members = links.where.not(revoked_at: nil).order(revoked_at: :desc)
      @family_member = FamilyMember.new(resident: @resident)
      @family_users = User.with_role(:family).includes(:profile).order(:email)
    end

    def family_member_params
      params.require(:family_member).permit(:user_id, :relationship)
    end
  end
end
