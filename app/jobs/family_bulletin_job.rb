class FamilyBulletinJob < ApplicationJob
  queue_as :default

  def perform(month = Date.current.prev_month)
    FamilyMember.active.includes(:user, resident: :consents).find_each do |family_member|
      next unless family_member.accessible?

      FamilyBulletinMailer.monthly(family_member: family_member, month: month).deliver_now
    end
  end
end
