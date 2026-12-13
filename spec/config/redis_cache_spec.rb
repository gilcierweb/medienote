require 'rails_helper'

RSpec.describe 'Redis cache store' do
  it 'can be built from the bundle' do
    store = ActiveSupport::Cache.lookup_store(:redis_cache_store, url: 'redis://localhost:6379/1')

    expect(store).to be_a(ActiveSupport::Cache::RedisCacheStore)
  end
end
