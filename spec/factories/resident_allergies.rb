# == Schema Information
#
# Table name: resident_allergies
#
#  id          :bigint           not null, primary key
#  reaction    :text
#  severity    :integer          not null
#  substance   :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  resident_id :bigint           not null
#
# Indexes
#
#  index_resident_allergies_on_resident_id_and_lower_substance  (resident_id, lower((substance)::text)) UNIQUE
#
# Foreign Keys
#
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#
FactoryBot.define do
  factory :resident_allergy do
    resident
    substance { 'Penicilina' }
    severity { :moderate }
    reaction { 'Urticária' }
  end
end
