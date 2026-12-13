# == Schema Information
#
# Table name: consents
#
#  id            :bigint           not null, primary key
#  evidence      :text
#  granted_at    :datetime         not null
#  legal_basis   :integer          not null
#  purpose       :integer          not null
#  revoked_at    :datetime
#  subject_type  :string           not null
#  version       :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  granted_by_id :bigint           not null
#  subject_id    :bigint           not null
#
# Indexes
#
#  index_consents_on_granted_by_id                            (granted_by_id)
#  index_consents_on_subject                                  (subject_type,subject_id)
#  index_consents_on_subject_type_and_subject_id_and_purpose  (subject_type,subject_id,purpose)
#
# Foreign Keys
#
#  fk_rails_...  (granted_by_id => users.id) ON DELETE => restrict
#
class Consent < ApplicationRecord
  belongs_to :subject, polymorphic: true
  belongs_to :granted_by, class_name: "User"

  enum :purpose, { care: 0, family_communication: 1, photo: 2, research: 3 }, validate: true
  enum :legal_basis, { health_protection: 0, legal_obligation: 1, consent: 2, contract: 3 }, validate: true

  audited

  validates :granted_at, presence: true
  validate :revocation_after_grant

  normalizes :evidence, :version, with: ->(value) { value.strip.presence }

  scope :active, -> { where(revoked_at: nil) }

  def revoked?
    revoked_at.present?
  end

  private

  def revocation_after_grant
    return if granted_at.blank? || revoked_at.blank? || revoked_at >= granted_at

    errors.add(:revoked_at, :before_grant)
  end
end
