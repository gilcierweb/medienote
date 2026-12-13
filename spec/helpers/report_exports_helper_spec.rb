require 'rails_helper'

RSpec.describe ReportExportsHelper, type: :helper do
  describe '#report_export_status_badge_class' do
    it 'maps the export status to a badge class' do
      expect(helper.report_export_status_badge_class(instance_double(ReportExport, status: 'pending'))).to eq('badge-warning')
      expect(helper.report_export_status_badge_class(instance_double(ReportExport, status: 'processing'))).to eq('badge-info')
      expect(helper.report_export_status_badge_class(instance_double(ReportExport, status: 'completed'))).to eq('badge-success')
      expect(helper.report_export_status_badge_class(instance_double(ReportExport, status: 'failed'))).to eq('badge-error')
    end
  end
end
