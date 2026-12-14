class TwoFactorsController < AuthenticatedController
  skip_before_action :require_otp_verification!

  def show
    @enabled = current_user.otp_enabled?
    return if @enabled

    session[:otp_candidate_secret] ||= Totp.generate_secret
    @secret = session[:otp_candidate_secret]
    @provisioning_uri = Totp.new(@secret).provisioning_uri(account: current_user.email, issuer: "MedieNote")
  end

  def create
    secret = session[:otp_candidate_secret]
    timestep = secret.present? ? Totp.new(secret).verify(params[:code]) : nil

    if timestep
      current_user.enable_otp!(secret, timestep)
      @recovery_codes = current_user.generate_recovery_codes!
      session.delete(:otp_candidate_secret)
      session[:otp_verified_user_id] = current_user.id
      render :recovery_codes
    else
      redirect_to two_factor_path, alert: t(".invalid")
    end
  end

  # Disabling also asks for a code: a stolen session alone cannot turn it off.
  # A recovery code counts as the second factor too.
  def destroy
    if current_user.verify_otp(params[:code]) || current_user.verify_recovery_code(params[:code])
      current_user.disable_otp!
      session.delete(:otp_verified_user_id)
      redirect_to two_factor_path, notice: t(".success")
    else
      redirect_to two_factor_path, alert: t(".invalid")
    end
  end

  def recovery_codes
    return redirect_to(two_factor_path) unless current_user.otp_enabled?

    if current_user.verify_otp(params[:code])
      @recovery_codes = current_user.generate_recovery_codes!
      render :recovery_codes
    else
      redirect_to two_factor_path, alert: t(".invalid")
    end
  end

  def verify_form
    return redirect_to(dashboard_path) unless current_user.otp_enabled?
    return redirect_to(dashboard_path) if session[:otp_verified_user_id] == current_user.id

    render :verify_form
  end

  def verify
    return redirect_to(dashboard_path) unless current_user.otp_enabled?

    if current_user.verify_otp(params[:code]) || current_user.verify_recovery_code(params[:code])
      session[:otp_verified_user_id] = current_user.id
      redirect_to dashboard_path, notice: t(".success")
    else
      redirect_to verify_two_factor_path, alert: t(".invalid")
    end
  end
end
