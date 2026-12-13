module Residents
  class PhotosController < ApplicationController
    before_action :authenticate_user!
    before_action :set_resident

    def show
      authorize! :read, @resident

      unless @resident.photo.attached?
        return redirect_to resident_path(@resident), alert: t(".missing_photo")
      end

      response.headers["Cache-Control"] = "private, no-store"
      send_data @resident.photo.download,
                type: @resident.photo.blob.content_type,
                disposition: :inline,
                filename: @resident.photo.filename.to_s
    end

    private

    def set_resident
      @resident = Resident.find_by!(public_uuid: params[:resident_id])
    end
  end
end
