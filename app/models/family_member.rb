# == Schema Information
#
# Table name: family_members
#
#  id               :bigint           not null, primary key
#  authorized_at    :datetime         not null
#  relationship     :integer          not null
#  revoked_at       :datetime
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  authorized_by_id :bigint           not null
#  resident_id      :bigint           not null
#  user_id          :bigint           not null
#
# Indexes
#
#  index_family_members_on_active_resident_and_user  (resident_id,user_id) UNIQUE WHERE (revoked_at IS NULL)
#  index_family_members_on_authorized_by_id          (authorized_by_id)
#  index_family_members_on_resident_id               (resident_id)
#  index_family_members_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (authorized_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#  fk_rails_...  (user_id => users.id) ON DELETE => restrict
#
class FamilyMember < ApplicationRecord
  belongs_to :resident
  belongs_to :user
  belongs_to :authorized_by, class_name: "User"

  enum :relationship, { child: 0, spouse: 1, guardian: 2, other: 3 }, validate: true

  audited

  scope :active, -> { where(revoked_at: nil) }

  validates :authorized_at, presence: true
  validates :user_id, uniqueness: { scope: :resident_id, conditions: -> { where(revoked_at: nil) } }
  validate :revocation_after_authorization
  validate :user_has_family_role
  validate :family_communication_consent, on: :create

  def active?
    revoked_at.nil?
  end

  # The link alone is not enough: the role can be removed and the consent
  # revoked after the link was created.
  def accessible?
    active? && user.has_role?(:family) && resident.family_communication_consented?
  end

  # Revocation is the privacy-safe direction: it must never be blocked by
  # unrelated validations (for example a family role removed later).
  def revoke!(at: Time.current)
    assign_attributes(revoked_at: at)
    save!(validate: false)
  end

  private

  def revocation_after_authorization
    return if authorized_at.blank? || revoked_at.blank? || revoked_at >= authorized_at

    errors.add(:revoked_at, :before_authorization)
  end

  def user_has_family_role
    return if user.nil? || user.has_role?(:family)

    errors.add(:user, :family_role_required)
  end

  def family_communication_consent
    return if resident.nil? || resident.family_communication_consented?

    errors.add(:resident, :family_communication_consent_required)
  end
end
