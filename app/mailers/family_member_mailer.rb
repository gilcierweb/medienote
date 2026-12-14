class FamilyMemberMailer < ApplicationMailer
  def access_granted(family_member)
    @family_member = family_member
    @resident = family_member.resident
    @portal_url = family_resident_url(@resident)

    mail(to: family_member.user.email, subject: t(".subject"))
  end
end
