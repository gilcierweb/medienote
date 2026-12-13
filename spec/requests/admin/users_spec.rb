require 'rails_helper'

RSpec.describe 'Admin::Users', type: :request do
  let(:admin) { create(:user, :admin) }
  let(:manager) { create(:user, :manager) }

  let(:valid_params) do
    {
      user: {
        email: 'new.nurse@medienote.test',
        password: 'password123',
        role: 'nurse',
        profile_attributes: { full_name: 'New Nurse', phone: '11999990000' }
      }
    }
  end

  describe 'GET /admin/users' do
    it 'allows admin' do
      sign_in admin

      get admin_users_path

      expect(response).to have_http_status(:ok)
    end

    it 'denies manager' do
      sign_in manager

      get admin_users_path

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'GET /admin/users/:id' do
    it 'shows an account to admin' do
      sign_in admin
      user = create(:user, :caregiver)

      get admin_user_path(user)

      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /admin/users' do
    it 'creates user, profile and role as admin' do
      sign_in admin

      expect { post admin_users_path, params: valid_params }
        .to change(User, :count).by(1)
        .and change(Profile, :count).by(1)

      created_user = User.find_by(email: 'new.nurse@medienote.test')
      expect(created_user.has_role?(:nurse)).to be(true)
      expect(created_user.profile.full_name).to eq('New Nurse')
      expect(response).to redirect_to(admin_user_path(created_user))
    end

    it 'denies manager without creating anything' do
      sign_in manager

      expect { post admin_users_path, params: valid_params }.not_to change(User, :count)
      expect(response).to redirect_to(root_path)
    end

    it 'does not persist a partial account when the profile is invalid' do
      sign_in admin
      invalid_params = {
        user: valid_params[:user].merge(profile_attributes: { full_name: '' })
      }

      expect { post admin_users_path, params: invalid_params }.not_to change(User, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  describe 'PATCH /admin/users/:id' do
    it 'updates the account as admin' do
      sign_in admin
      user = create(:user, :caregiver)

      patch admin_user_path(user), params: {
        user: { role: 'nurse', profile_attributes: { full_name: 'Updated Name' } }
      }

      expect(response).to redirect_to(admin_user_path(user))
      expect(user.reload.has_role?(:nurse)).to be(true)
      expect(user.profile.reload.full_name).to eq('Updated Name')
    end

    it 'denies manager without mutating the account' do
      sign_in manager
      user = create(:user, :caregiver)

      patch admin_user_path(user), params: { user: { role: 'admin' } }

      expect(response).to redirect_to(root_path)
      expect(user.reload.has_role?(:admin)).to be(false)
    end
  end
end
