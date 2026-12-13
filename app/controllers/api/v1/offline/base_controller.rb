class Api::V1::Offline::BaseController < ApplicationController
  layout false

  before_action :require_authenticated_user!
  before_action :verify_device!

  rescue_from CanCan::AccessDenied do
    render_error("forbidden", :forbidden)
  end

  rescue_from ActionController::ParameterMissing do
    render_error("invalid_payload", :unprocessable_content)
  end

  private

  def require_authenticated_user!
    return if user_signed_in?

    render_error("unauthenticated", :unauthorized)
  end

  def verify_device!
    device = Device.find_by(device_id: device_id)
    return render_error("device_user_mismatch", :forbidden) if device.nil? || device.user_id != current_user.id
    return render_error("device_revoked", :forbidden) unless device.active?
    return render_error("forbidden", :forbidden) unless device.authorized?(device_secret)

    device.update_column(:last_used_at, Time.current)
    @device = device
  end

  def device_id
    value = params[:device_id].presence || request.headers["X-Device-Id"]

    value.to_s
  end

  def device_secret
    request.headers["X-Device-Secret"].to_s
  end

  def render_error(code, status)
    render json: { code: code, message: t("api.v1.offline.errors.#{code}") }, status: status
  end
end
