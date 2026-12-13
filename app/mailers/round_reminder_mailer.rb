class RoundReminderMailer < ApplicationMailer
  def pending_rounds(recipient:, residents:, shift:)
    @recipient = recipient
    @residents = residents
    @shift = shift

    mail(to: recipient.email, subject: t(".subject", shift: shift.name, date: I18n.l(Date.current)))
  end
end
