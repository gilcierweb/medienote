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
FactoryBot.define do
  factory :consent do
    subject { association :resident }
    purpose { :photo }
    legal_basis { :consent }
    granted_by { association :user, :manager }
    granted_at { Time.current }
    evidence { 'Termo de consentimento assinado.' }
    version { '1.0' }

    trait :revoked do
      granted_at { 2.days.ago }
      revoked_at { 1.day.ago }
    end
  end
end
