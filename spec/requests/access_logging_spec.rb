require 'rails_helper'

RSpec.describe 'Access logging', type: :request do
  let(:manager) { create(:user, :manager) }
  let(:resident) { create(:resident) }

  before { sign_in manager }

  it 'logs a resident view' do
    expect { get resident_path(resident) }.to change(AccessLog, :count).by(1)

    expect(AccessLog.last).to have_attributes(user: manager, resource: resident, action: 'view')
  end

  it 'logs a daily record view' do
    record = create(:daily_record, resident: resident)

    expect { get daily_record_path(record) }.to change(AccessLog, :count).by(1)
    expect(AccessLog.last.resource).to eq(record)
  end

  it 'logs a monthly report view' do
    expect do
      get resident_monthly_report_path(resident_id: resident.public_uuid, month: Date.current.strftime('%Y-%m'))
    end.to change(AccessLog, :count).by(1)

    expect(AccessLog.last.resource).to eq(resident)
  end

  it 'logs a PDF download' do
    export = create(:report_export, resident: resident, month: Date.current.beginning_of_month)
    export.pdf.attach(io: StringIO.new('%PDF-1.4'), filename: 'relatorio.pdf', content_type: 'application/pdf')
    export.completed!

    expect { get report_export_path(export, format: :pdf) }.to change(AccessLog, :count).by(1)
    expect(AccessLog.last).to have_attributes(resource: export, action: 'download')
  end
end
