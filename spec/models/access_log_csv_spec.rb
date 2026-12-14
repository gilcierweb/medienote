require 'rails_helper'

RSpec.describe AccessLogCsv do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident, full_name: 'Maria Acesso') }

  it 'exports one row per log with a readable resource' do
    create(:access_log, user: manager, resource: resident, action: 'view', ip_address: '10.0.0.1')

    csv = described_class.new(AccessLog.all).to_csv

    lines = csv.lines
    expect(lines.first).to eq("data,usuario,recurso,acao,ip\n")
    expect(lines.second).to include(manager.email)
    expect(lines.second).to include('Maria Acesso')
    expect(lines.second).to include('view')
    expect(lines.second).to include('10.0.0.1')
  end

  it 'escapes commas and quotes' do
    resident.update!(full_name: 'Silva, "Maria"')
    create(:access_log, user: manager, resource: resident)

    row = described_class.new(AccessLog.all).to_csv.lines.second

    expect(row).to include('"Silva, ""Maria"""')
  end
end
