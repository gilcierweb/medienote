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
class Resident < ApplicationRecord
  ALLOWED_PHOTO_CONTENT_TYPES = %w[image/jpeg image/png].freeze
  MAX_PHOTO_SIZE = 5.megabytes

  enum :status, { active: 0, inactive: 1, archived: 2 }

  has_many :daily_records, dependent: :restrict_with_error
  has_many :report_exports, dependent: :restrict_with_error
  has_many :allergies, class_name: "ResidentAllergy", dependent: :restrict_with_error
  has_many :medication_prescriptions, dependent: :restrict_with_error
  has_many :data_subject_requests, dependent: :restrict_with_error
  has_many :family_members, dependent: :restrict_with_error
  has_many :consents, as: :subject, dependent: :restrict_with_error
  has_one_attached :photo

  audited
  attr_readonly :public_uuid

  before_validation :assign_public_uuid, on: :create
  after_update :revoke_family_access, if: :saved_change_to_status?

  validates :full_name, presence: true
  validate :birth_date_not_in_future
  validate :photo_format
  validate :photo_consent, if: -> { attachment_changes["photo"].present? }

  def to_param
    public_uuid
  end

  # Accessory purpose (family communication): needs a recorded, active consent.
  def family_communication_consented?
    consents.any? { |consent| consent.purpose == "family_communication" && !consent.revoked? }
  end

  private

  # Death or discharge: the family link ends immediately; the history and the
  # access logs stay under the retention policy.
  def revoke_family_access
    return if active?

    family_members.active.find_each(&:revoke!)
  end

  def assign_public_uuid
    self.public_uuid ||= SecureRandom.uuid
  end

  def birth_date_not_in_future
    return if birth_date.blank? || birth_date <= Date.current

    errors.add(:birth_date, :in_future)
  end

  def photo_format
    return unless photo.attached?

    # Active Storage identifies the content from the file itself when attaching,
    # so this is the detected type, not the extension declared by the client.
    blob = photo.blob
    errors.add(:photo, :too_large) if blob.byte_size > MAX_PHOTO_SIZE
    errors.add(:photo, :invalid_content_type) unless ALLOWED_PHOTO_CONTENT_TYPES.include?(blob.content_type)
  end

  # A resident photo is an accessory purpose: it needs a recorded consent.
  def photo_consent
    return if consents.any? { |consent| consent.purpose == "photo" && !consent.revoked? }

    errors.add(:photo, :consent_required)
  end
end
