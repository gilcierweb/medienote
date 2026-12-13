module ClientIdentifiable
  extend ActiveSupport::Concern

  included do
    before_validation :assign_client_uuid, on: :create

    validates :client_uuid, presence: true, uniqueness: true
  end

  private

  def assign_client_uuid
    self.client_uuid ||= SecureRandom.uuid
  end
end
