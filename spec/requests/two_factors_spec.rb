require 'rails_helper'

RSpec.describe 'TwoFactors', type: :request do
  let(:user) { create(:user) }

  describe 'enabling' do
    it 'enables two factor after a valid code and shows the recovery codes once' do
      sign_in user
      get two_factor_path
      secret = response.body[/[A-Z2-7]{32}/]

      post two_factor_path, params: { code: Totp.new(secret).code }

      expect(user.reload.otp_enabled?).to be(true)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Códigos de recuperação')
      expect(user.otp_recovery_codes.size).to eq(User::RECOVERY_CODE_COUNT)
    end

    it 'shows a QR code for the authenticator app' do
      sign_in user
      get two_factor_path

      expect(response.body).to include('qr-code')
      expect(response.body).to match(/<svg[^>]*>/)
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

    it 'accepts a recovery code once' do
      user.update!(otp_secret: Totp.generate_secret, otp_required_for_login: true)
      codes = user.generate_recovery_codes!
      sign_in user

      post verify_two_factor_path, params: { code: codes.first }

      expect(response).to redirect_to(dashboard_path)
      expect(user.reload.otp_recovery_codes.size).to eq(codes.size - 1)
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

    it 'disables two factor with a recovery code' do
      user.update!(otp_secret: Totp.generate_secret, otp_required_for_login: true)
      codes = user.generate_recovery_codes!
      sign_in user

      delete two_factor_path, params: { code: codes.first }

      expect(user.reload.otp_enabled?).to be(false)
      expect(response).to redirect_to(two_factor_path)
    end
  end

  describe 'recovery codes' do
    let!(:secret) { Totp.generate_secret }

    before do
      user.update!(otp_secret: secret, otp_required_for_login: true)
      user.generate_recovery_codes!
      sign_in user
    end

    it 'regenerates the codes with a valid code' do
      post two_factor_recovery_codes_path, params: { code: Totp.new(secret).code }

      expect(response).to have_http_status(:ok)
      expect(user.reload.otp_recovery_codes.size).to eq(User::RECOVERY_CODE_COUNT)
    end

    it 'does not regenerate the codes with an invalid code' do
      old_digests = user.otp_recovery_codes

      post two_factor_recovery_codes_path, params: { code: '0000000' }

      expect(response).to redirect_to(two_factor_path)
      expect(user.reload.otp_recovery_codes).to eq(old_digests)
    end
  end
end
