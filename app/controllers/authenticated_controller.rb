# Base for every HTML page that requires a signed in user. Authorization stays
# in each controller (CanCan); this base only centralizes the session check and
# the authenticated shell.
class AuthenticatedController < ApplicationController
  include AccessLogging

  before_action :authenticate_user!
  before_action :preload_current_user

  layout "admin"

  private

  # The shell renders the current user's name and role, so load both
  # associations once instead of letting the views trigger lazy queries.
  # On redirects nothing is rendered and the preload is unused (Bullet's
  # AVOID warning in development), but dropping it breaks rendered pages.
  def preload_current_user
    ActiveRecord::Associations::Preloader.new(records: [ current_user ], associations: %i[profile roles]).call
  end
end
