# == Schema Information
#
# Table name: residents
#
#  id           :bigint           not null, primary key
#  admission_on :date
#  birth_date   :date
#  full_name    :string           not null
#  public_uuid  :uuid             not null
#  room_number  :string
#  status       :integer          default("active"), not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#
# Indexes
#
#  index_residents_on_public_uuid                  (public_uuid) UNIQUE
#  index_residents_on_status_and_full_name_and_id  (status,full_name,id)
#
FactoryBot.define do
  factory :resident do
    full_name { 'Maria Synthetic' }
    birth_date { 80.years.ago.to_date }
    admission_on { 2.years.ago.to_date }
    room_number { '101' }
    status { :active }

    trait :with_photo do
      after(:create) do |resident|
        resident.consents.create!(
          purpose: :photo, legal_basis: :consent,
          granted_by: FactoryBot.create(:user, :manager), granted_at: Time.current
        )
        resident.photo.attach(
          io: File.open(Rails.root.join('spec/fixtures/files/photo.png')),
          filename: 'photo.png',
          content_type: 'image/png'
        )
      end
    end
  end
end
