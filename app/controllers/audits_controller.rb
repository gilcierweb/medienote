class AuditsController < ApplicationController
  include Pagy::Method

  before_action :authenticate_user!

  def index
    authorize! :read, Audited::Audit
    @pagy, @audits = pagy(:offset, filtered_audits, limit: 20)
    @users = User.order(:email)
  end

  def show
    authorize! :read, Audited::Audit
    @audit = Audited::Audit.includes(:user).find(params[:id])
  end

  private

  def filtered_audits
    audits = Audited::Audit.includes(:user).order(created_at: :desc)
    audits = audits.where(auditable_type: params[:resource]) if params[:resource].present?
    audits = audits.where(user_id: params[:user_id]) if params[:user_id].present?
    audits = audits.where(created_at: period) if period
    audits
  end

  def period
    return if params[:from].blank? && params[:to].blank?

    from = params[:from].present? ? Time.zone.parse(params[:from]) : Time.zone.at(0)
    to = params[:to].present? ? Time.zone.parse(params[:to]).end_of_day : Time.current

    from..to
  rescue ArgumentError
    nil
  end
end
