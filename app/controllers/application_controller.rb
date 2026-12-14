class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  layout :layout_by_controller

  helper_method :current_shift

  before_action :sync_pagy_locale

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: t("errors.unauthorized"), status: :see_other
  end

  protected

  def after_sign_in_path_for(_resource)
    session.delete(:otp_verified_user_id)
    dashboard_path
  end

  private

  # Escape LIKE wildcards typed by the user.
  def like_pattern(value)
    "%#{ActiveRecord::Base.sanitize_sql_like(value.to_s)}%"
  end

  # Pagy 43 uses its own I18n and defaults to English.
  def sync_pagy_locale
    Pagy::I18n.locale = I18n.locale
  end

  # The shift in progress drives the round, the dashboard and offline packages.
  # Without a configured shift, the first active one is used.
  def current_shift
    @current_shift ||= Shift.current || Shift.active.ordered.first
  end

  # Devise views live under app/views/users and render inside the auth layout.
  def layout_by_controller
    devise_controller? ? "auth" : "application"
  end
end
