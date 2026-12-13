# SimpleCov is configured directly in spec/rails_helper.rb before environment boot

require 'simplecov'
SimpleCov.start 'rails' do
  add_filter 'channels'
  add_filter 'mailers'
end
