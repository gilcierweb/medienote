module ServiceWorkerHelpers
  # The PWA service worker survives Capybara's cookie reset and can claim the
  # page mid-interaction, swallowing clicks; drop it and its cache first.
  def clear_service_workers
    uri = URI.parse(page.current_url)
    page.driver.browser.execute_cdp(
      'Storage.clearDataForOrigin',
      origin: "#{uri.scheme}://#{uri.host}:#{uri.port}",
      storageTypes: 'service_workers,cache_storage'
    )
  end
end

RSpec.configure do |config|
  config.include ServiceWorkerHelpers, type: :feature
end
