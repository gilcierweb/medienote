class PendingRoundsNotificationJob < ApplicationJob
  queue_as :default

  def perform
    shift = Shift.current || Shift.active.ordered.first
    return if shift.nil?

    residents = Resident.active.where.not(
      id: DailyRecord.where(recorded_on: Date.current, shift: shift).select(:resident_id)
    ).order(:full_name, :id).to_a
    return if residents.empty?

    recipients = User.joins(:roles).where(roles: { name: %w[manager nurse] }).distinct.includes(:profile)
    recipients.find_each do |recipient|
      RoundReminderMailer.pending_rounds(recipient: recipient, residents: residents, shift: shift).deliver_now
    end
  end
end
