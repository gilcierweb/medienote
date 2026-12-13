class DevicesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_device, only: :destroy

  def index
    authorize! :read, Device
    @devices = Device.accessible_by(current_ability).includes(:user).order(:id)
  end

  def create
    authorize! :create, Device
    device = current_user.devices.new(device_id: device_params[:device_id],
                                      secret: device_params[:secret],
                                      expires_at: Device::EXPIRES_IN.from_now)

    if device.save
      respond_to do |format|
        format.html { redirect_to devices_path, notice: t('.success') }
        format.json { render json: { device_id: device.device_id, expires_at: device.expires_at }, status: :created }
      end
    else
      respond_to do |format|
        format.html { redirect_to devices_path, alert: device.errors.full_messages.to_sentence }
        format.json { render json: { errors: device.errors.full_messages }, status: :unprocessable_content }
      end
    end
  end

  def destroy
    authorize! :destroy, @device
    @device.revoke!

    redirect_to devices_path, notice: t('.success'), status: :see_other
  end

  private

  def set_device
    @device = Device.find_by!(device_id: params[:id])
  end

  def device_params
    params.expect(device: %i[device_id secret])
  end
end
