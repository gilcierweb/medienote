require 'rails_helper'

RSpec.describe 'Log filtering' do
  def filtered(params)
    ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters).filter(params)
  end

  it 'filters credentials and tokens' do
    result = filtered(password: 'secret', token: 'abc', secret: 'xyz')

    expect(result.values.uniq).to eq([ '[FILTERED]' ])
  end

  it 'filters personal and care data' do
    result = filtered(email: 'person@example.test', phone: '11999990000', general_notes: 'nota', description: 'desc')

    expect(result.values.uniq).to eq([ '[FILTERED]' ])
  end
end
