# frozen_string_literal: true

class Ability
  include CanCan::Ability

  def initialize(user)
    return if user.nil?

    can %i[read update], Profile, user_id: user.id

    return unless user.has_role?(:admin)

    can :manage, User
    can :manage, Profile
  end
end
