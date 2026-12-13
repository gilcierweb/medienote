require 'rails_helper'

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
RSpec.describe Consent do
  it 'is valid with a subject, purpose, basis and grant' do
    expect(build(:consent)).to be_valid
  end

  it 'requires granted_at' do
    consent = build(:consent, granted_at: nil)

    expect(consent).not_to be_valid
    expect(consent.errors[:granted_at]).to be_present
  end

  it 'requires granted_by' do
    consent = build(:consent, granted_by: nil)

    expect(consent).not_to be_valid
    expect(consent.errors[:granted_by]).to be_present
  end

  it 'stores blank evidence and version as nil' do
    consent = create(:consent, evidence: '  ', version: '')

    consent.reload
    expect(consent.evidence).to be_nil
    expect(consent.version).to be_nil
  end

  it 'rejects a revocation before the grant' do
    consent = build(:consent, granted_at: 1.day.ago, revoked_at: 2.days.ago)

    expect(consent).not_to be_valid
    expect(consent.errors[:revoked_at]).to be_present
  end

  it 'tracks active consents' do
    active = create(:consent)
    create(:consent, :revoked)

    expect(described_class.active).to contain_exactly(active)
  end
end
