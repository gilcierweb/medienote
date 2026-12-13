# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return if user.nil?

    can %i[read update], Profile, user_id: user.id
    can :read, Resident

    if user.has_role?(:admin) || user.has_role?(:manager)
      can :manage, Resident
    end

    return unless user.has_role?(:admin)

    can :manage, User
    can :manage, Profile
  end
end
