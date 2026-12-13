require "capybara/rspec"
require "selenium-webdriver"

# Register a headless Chrome driver that works in both local and CI environments.
# Uses --no-sandbox and --disable-dev-shm-usage for CI compatibility.
Capybara.register_driver :headless_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument("--headless=new")
  options.add_argument("--no-sandbox")
  options.add_argument("--disable-dev-shm-usage")
  options.add_argument("--disable-gpu")
  options.add_argument("--window-size=1400,900")

  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

Capybara.default_driver    = :rack_test
Capybara.javascript_driver = :headless_chrome
Capybara.default_max_wait_time = 10

# ChromeDriver 159 rejects the "*" origin Capybara 3.40 sends when clearing
# storage after each example. The session is already reset by that point.
module ChromeStorageResetFallback
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError
    nil
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageResetFallback)
