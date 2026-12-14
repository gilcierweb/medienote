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
class ResidentAllergy < ApplicationRecord
  belongs_to :resident

  enum :severity, { mild: 0, moderate: 1, severe: 2 }, validate: true

  audited

  normalizes :substance, with: ->(substance) { substance.strip }

  validates :substance, presence: true, uniqueness: { scope: :resident_id, case_sensitive: false }
  validates :reaction, length: { maximum: 1_000 }, allow_blank: true
end
