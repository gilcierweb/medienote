RSpec.configure do |config|
  config.include Devise::Test::IntegrationHelpers, type: :request
  config.include Devise::Test::IntegrationHelpers, type: :feature
  config.include Devise::Test::IntegrationHelpers, type: :system
  config.include Warden::Test::Helpers, type: :feature
  config.include Warden::Test::Helpers, type: :system

  config.after(type: :feature) { Warden.test_reset! }
  config.after(type: :system) { Warden.test_reset! }
end
