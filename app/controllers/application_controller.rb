class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  layout :layout_by_controller

  before_action :sync_pagy_locale

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: t("errors.unauthorized"), status: :see_other
  end

  protected

  def after_sign_in_path_for(_resource)
    dashboard_path
  end

  private

  # Pagy 43 uses its own I18n and defaults to English.
  def sync_pagy_locale
    Pagy::I18n.locale = I18n.locale
  end

  # Devise views live under app/views/users and render inside the auth layout.
  def layout_by_controller
    devise_controller? ? "auth" : "application"
  end
end
