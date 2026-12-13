class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  rescue_from CanCan::AccessDenied do
    redirect_to root_path, alert: t("errors.unauthorized"), status: :see_other
  end

  protected

  def after_sign_in_path_for(_resource)
    dashboard_path
  end
end
