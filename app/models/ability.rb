# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return if user.nil?

    can %i[read update], Profile, user_id: user.id
    can :create, Device
    can %i[read destroy], Device, user_id: user.id

    if user.has_role?(:admin) || user.has_role?(:manager)
      can :manage, Resident
      can :manage, DailyRecord
      can :manage, MedicationPrescription
      can :manage, MedicationAdministration
      can :manage, ResidentAllergy
      can :manage, DataSubjectRequest
      can :manage, Consent
      can :manage, FamilyMember
      can :read, DailyRecordIncident
      can :read, Audited::Audit
      can :read, AccessLog
      can %i[read create], ReportExport
      can %i[read destroy], Device
    elsif user.has_role?(:family)
      can :read, FamilyMember, user_id: user.id
    elsif user.has_role?(:nurse) || user.has_role?(:caregiver)
      can :read, Resident
      can :read, DailyRecord
      can :read, DailyRecordIncident
      can :create, DailyRecord
      can :update, DailyRecord do |record|
        record.author_id == user.id && record.draft?
      end

      if user.has_role?(:nurse)
        can :create_addendum, DailyRecord
        can :manage, MedicationPrescription
        can :manage, MedicationAdministration
        can :manage, ResidentAllergy
      else
        can :create_addendum, DailyRecord, author_id: user.id
        can :read, MedicationPrescription
        can :create, MedicationAdministration
        can :check, MedicationAdministration
        cannot %i[create check], MedicationAdministration do |administration|
          administration.medication_prescription&.high_alert?
        end
      end
    end

    return unless user.has_role?(:admin)

    can :manage, User
    can :manage, Profile
  end
end
