class OfflineDataCleanupJob < ApplicationJob
  queue_as :maintenance

  # Proposed retention until a product policy exists: 90 days for sync
  # receipts (RN-038) and for devices after expiry or revocation.
  RETENTION = 90.days

  def perform
    Device.where(expires_at: ..RETENTION.ago)
          .or(Device.where(revoked_at: ..RETENTION.ago))
          .delete_all
    OfflineSyncReceipt.where(created_at: ..RETENTION.ago).delete_all
  end
end
