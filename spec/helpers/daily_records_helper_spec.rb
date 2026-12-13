require 'rails_helper'

RSpec.describe DailyRecordsHelper, type: :helper do
  describe '#daily_record_status_badge_class' do
    it 'maps the record status to a badge class' do
      expect(helper.daily_record_status_badge_class(instance_double(DailyRecord, status: 'draft'))).to eq('badge-warning')
      expect(helper.daily_record_status_badge_class(instance_double(DailyRecord, status: 'completed'))).to eq('badge-success')
    end
  end

  describe '#incident_severity_badge_class' do
    it 'maps the incident severity to a badge class' do
      expect(helper.incident_severity_badge_class(instance_double(DailyRecordIncident, severity: 'low'))).to eq('badge-info')
      expect(helper.incident_severity_badge_class(instance_double(DailyRecordIncident, severity: 'medium'))).to eq('badge-warning')
      expect(helper.incident_severity_badge_class(instance_double(DailyRecordIncident, severity: 'high'))).to eq('badge-error')
    end
  end
end
