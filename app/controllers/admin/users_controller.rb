module Admin
  class UsersController < ApplicationController
    before_action :authenticate_user!
    before_action :authorize_account_management
    before_action :set_user, only: %i[show edit update]

    def index
      @users = User.includes(:profile, :roles).order(:email)
    end

    def show; end

    def new
      @user = User.new
      @user.build_profile
    end

    def create
      @user = User.new(account_params)
      @user.build_profile if @user.profile.nil?

      if account_valid? && persist_account(@user)
        redirect_to admin_user_path(@user), notice: t(".success")
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit; end

    def update
      @user.assign_attributes(account_params)

      if account_valid? && persist_account(@user)
        redirect_to admin_user_path(@user), notice: t(".success")
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def authorize_account_management
      authorize! :manage, User
    end

    def set_user
      @user = User.includes(:profile, :roles).find(params[:id])
      @user.build_profile if @user.profile.nil?
    end

    def account_params
      credentials_params.merge(profile_params)
    end

    def credentials_params
      params.require(:user).permit(:email, :password, :password_confirmation)
    end

    def profile_params
      params.require(:user).permit(profile_attributes: %i[full_name phone])
    end

    def role_param
      params[:user][:role]
    end

    def account_valid?
      attributes_valid = @user.valid?
      role_valid = User::ROLE_NAMES.include?(role_param)
      @user.errors.add(:role, :inclusion) unless role_valid

      attributes_valid && role_valid
    end

    def persist_account(user)
      User.transaction do
        user.save!
        replace_role(user, role_param)
      end
      true
    rescue ActiveRecord::RecordInvalid
      false
    end

    def replace_role(user, role_name)
      current_role = user.roles.first&.name
      return if current_role == role_name

      user.remove_role(current_role) if current_role
      user.add_role(role_name)
    end
  end
end
