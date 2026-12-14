require 'rails_helper'

RSpec.describe 'Residents::FamilyMembers', type: :request do
  let(:resident) { create(:resident) }
  let(:manager) { create(:user, :manager) }
  let(:family_user) { create(:user, :family) }
  let(:consent) do
    resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                              granted_by: manager, granted_at: Time.current)
  end

  before { consent }

  describe 'GET /residents/:resident_id/family_members' do
    it 'lists the links for a manager' do
      sign_in manager

      get resident_family_members_path(resident)

      expect(response).to have_http_status(:ok)
    end

    it 'denies a nurse' do
      sign_in create(:user, :nurse)

      get resident_family_members_path(resident)

      expect(response).to redirect_to(root_path)
    end

    it 'denies a family user' do
      sign_in family_user

      get resident_family_members_path(resident)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'POST /residents/:resident_id/family_members' do
    let(:params) { { family_member: { user_id: family_user.id, relationship: 'child' } } }

    it 'creates the link with the current manager as authorizer' do
      sign_in manager

      expect do
        post resident_family_members_path(resident), params: params
      end.to change(FamilyMember, :count).by(1)

      link = FamilyMember.last
      expect(link).to have_attributes(resident: resident, user: family_user, authorized_by: manager,
                                      relationship: 'child')
      expect(link.authorized_at).to be_present
      expect(response).to redirect_to(resident_family_members_path(resident))
    end

    it 'notifies the linked family member' do
      sign_in manager

      expect do
        post resident_family_members_path(resident), params: params
      end.to have_enqueued_mail(FamilyMemberMailer, :access_granted)
    end

    it 'refuses the link without an active consent' do
      consent.update!(revoked_at: Time.current)
      sign_in manager

      expect do
        post resident_family_members_path(resident), params: params
      end.not_to change(FamilyMember, :count)

      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'denies a nurse' do
      sign_in create(:user, :nurse)

      expect do
        post resident_family_members_path(resident), params: params
      end.not_to change(FamilyMember, :count)

      expect(response).to redirect_to(root_path)
    end
  end

  describe 'PATCH /residents/:resident_id/family_members/:id/revoke' do
    it 'revokes the link without deleting it' do
      link = create(:family_member, resident: resident, user: family_user, authorized_by: manager)
      sign_in manager

      patch revoke_resident_family_member_path(resident, link)

      expect(link.reload.revoked_at).to be_present
      expect(FamilyMember.exists?(link.id)).to be(true)
      expect(response).to redirect_to(resident_family_members_path(resident))
    end

    it 'does not revoke a link of another resident' do
      other_resident = create(:resident)
      other_resident.consents.create!(purpose: :family_communication, legal_basis: :consent,
                                      granted_by: manager, granted_at: Time.current)
      other_link = create(:family_member, resident: other_resident, authorized_by: manager)
      sign_in manager

      patch revoke_resident_family_member_path(resident, other_link)

      expect(response).to have_http_status(:not_found)
      expect(other_link.reload.revoked_at).to be_nil
    end
  end
end
