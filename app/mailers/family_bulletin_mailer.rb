class FamilyBulletinMailer < ApplicationMailer
  def monthly(family_member:, month:)
    @family_member = family_member
    @resident = family_member.resident
    @month = month
    @summary = FamilySummary.new(@resident, dates: month.all_month)
    @portal_url = family_resident_url(@resident)

    mail(to: family_member.user.email, subject: t(".subject"))
  end
end
