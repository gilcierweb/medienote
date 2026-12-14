require 'rails_helper'

RSpec.describe 'TwoFactors', type: :request do
  let(:user) { create(:user) }

  describe 'enabling' do
    it 'enables two factor after a valid code' do
      sign_in user
      get two_factor_path
      secret = response.body[/[A-Z2-7]{32}/]

      post two_factor_path, params: { code: Totp.new(secret).code }

      expect(user.reload.otp_enabled?).to be(true)
      expect(response).to redirect_to(two_factor_path)
    end

    it 'does not enable with an invalid code' do
      sign_in user
      get two_factor_path

      post two_factor_path, params: { code: '0000000' }

      expect(user.reload.otp_enabled?).to be(false)
      expect(flash[:alert]).to be_present
    end
  end

  describe 'verification after sign in' do
    it 'blocks the dashboard until the code is verified' do
      secret = Totp.generate_secret
      user.update!(otp_secret: secret, otp_required_for_login: true)
      sign_in user

      get dashboard_path
      expect(response).to redirect_to(verify_two_factor_path)

      post verify_two_factor_path, params: { code: Totp.new(secret).code }
      expect(response).to redirect_to(dashboard_path)

      get dashboard_path
      expect(response).to have_http_status(:ok)
    end

    it 'rejects an invalid code' do
      user.update!(otp_secret: Totp.generate_secret, otp_required_for_login: true)
      sign_in user

      post verify_two_factor_path, params: { code: '0000000' }

      expect(response).to redirect_to(verify_two_factor_path)
      expect(flash[:alert]).to be_present
    end

    it 'does not block users without two factor' do
      sign_in user

      get dashboard_path

      expect(response).to have_http_status(:ok)
    end
  end

  describe 'disabling' do
    it 'disables two factor with a valid code' do
      secret = Totp.generate_secret
      user.update!(otp_secret: secret, otp_required_for_login: true)
      sign_in user

      delete two_factor_path, params: { code: Totp.new(secret).code }

      expect(user.reload.otp_enabled?).to be(false)
      expect(response).to redirect_to(two_factor_path)
    end

    it 'keeps two factor with an invalid code' do
      user.update!(otp_secret: Totp.generate_secret, otp_required_for_login: true)
      sign_in user

      delete two_factor_path, params: { code: '0000000' }

      expect(user.reload.otp_enabled?).to be(true)
    end
  end
end
