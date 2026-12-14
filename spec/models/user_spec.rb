require 'rails_helper'

# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  confirmation_sent_at   :datetime
#  confirmation_token     :string
#  confirmed_at           :datetime
#  current_sign_in_at     :datetime
#  current_sign_in_ip     :string
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  failed_attempts        :integer          default(0), not null
#  last_sign_in_at        :datetime
#  last_sign_in_ip        :string
#  locked_at              :datetime
#  otp_consumed_timestep  :bigint
#  otp_recovery_codes     :jsonb            not null
#  otp_required_for_login :boolean          default(FALSE), not null
#  otp_secret             :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  sign_in_count          :integer          default(0), not null
#  unconfirmed_email      :string
#  unlock_token           :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_confirmation_token    (confirmation_token) UNIQUE
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#  index_users_on_unlock_token          (unlock_token) UNIQUE
#
RSpec.describe User, type: :model do
  subject(:user) { build(:user) }

  it { is_expected.to be_valid }
  it { is_expected.to have_one(:profile) }

  it 'includes the trackable, lockable and timeoutable modules' do
    expect(described_class.devise_modules).to include(:trackable, :lockable, :timeoutable)
  end

  it 'does not allow public registration' do
    expect(described_class.devise_modules).not_to include(:registerable)
  end

  it 'requires a password with at least 10 characters' do
    user = build(:user, password: '123456789', password_confirmation: '123456789')
    expect(user).not_to be_valid
    expect(user.errors[:password]).to be_present

    user.password = user.password_confirmation = '1234567890'
    expect(user).to be_valid
  end

  describe 'two factor authentication' do
    let(:secret) { Totp.generate_secret }

    it 'encrypts the TOTP secret at rest' do
      user = create(:user, otp_secret: secret, otp_required_for_login: true)
      raw = described_class.connection.select_value("SELECT otp_secret FROM users WHERE id = #{user.id}")

      expect(raw).not_to include(secret)
      expect(user.reload.otp_secret).to eq(secret)
    end

    it 'accepts a valid code only once' do
      user = create(:user, otp_secret: secret, otp_required_for_login: true)
      code = Totp.new(secret).code

      expect(user.verify_otp(code)).to be(true)
      expect(user.verify_otp(code)).to be(false)
    end

    it 'rejects an invalid code' do
      user = create(:user, otp_secret: secret, otp_required_for_login: true)

      expect(user.verify_otp('0000000')).to be(false)
    end

    it 'enables and disables the second factor' do
      user = create(:user)
      totp = Totp.new(secret)

      user.enable_otp!(secret, totp.verify(totp.code))
      expect(user.reload.otp_enabled?).to be(true)

      user.disable_otp!
      expect(user.reload.otp_enabled?).to be(false)
    end

    it 'generates single-use recovery codes stored as digests' do
      user = create(:user)

      codes = user.generate_recovery_codes!

      expect(codes.size).to eq(described_class::RECOVERY_CODE_COUNT)
      expect(user.reload.otp_recovery_codes.size).to eq(codes.size)
      expect(user.otp_recovery_codes).not_to include(codes.first)

      expect(user.verify_recovery_code(codes.first)).to be(true)
      expect(user.verify_recovery_code(codes.first)).to be(false)
      expect(user.reload.otp_recovery_codes.size).to eq(codes.size - 1)
    end

    it 'rejects an invalid recovery code' do
      user = create(:user)
      user.generate_recovery_codes!

      expect(user.verify_recovery_code('invalido')).to be(false)
    end

    it 'clears the recovery codes when the second factor is disabled' do
      user = create(:user, otp_secret: secret, otp_required_for_login: true)
      user.generate_recovery_codes!

      user.disable_otp!

      expect(user.reload.otp_recovery_codes).to be_empty
    end
  end

  it 'keeps personal data out of the users table' do
    expect(described_class.column_names).not_to include('full_name', 'phone', 'role')
  end

  it 'assigns roles through rolify' do
    user.save!
    user.add_role(:nurse)

    expect(user.has_role?(:nurse)).to be(true)
  end

  it 'is not destroyed while a profile exists' do
    user = create(:user)
    create(:profile, user: user)

    expect(user.destroy).to be(false)
    expect(user.errors[:base]).to be_present
  end

  it 'enforces the profile foreign key at the database level' do
    profile = create(:profile)

    expect { profile.user.delete }
      .to raise_error(ActiveRecord::StatementInvalid, /profiles/)
  end
end
