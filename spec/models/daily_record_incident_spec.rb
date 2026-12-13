require 'rails_helper'

# == Schema Information
#
# Table name: daily_record_incidents
#
#  id              :bigint           not null, primary key
#  client_uuid     :uuid             not null
#  description     :text             not null
#  occurred_at     :datetime         not null
#  severity        :integer          default("low"), not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  daily_record_id :bigint           not null
#
# Indexes
#
#  idx_on_daily_record_id_occurred_at_479349bc16    (daily_record_id,occurred_at)
#  index_daily_record_incidents_on_client_uuid      (client_uuid) UNIQUE
#  index_daily_record_incidents_on_daily_record_id  (daily_record_id)
#
# Foreign Keys
#
#  fk_rails_...  (daily_record_id => daily_records.id) ON DELETE => restrict
#
RSpec.describe DailyRecordIncident, type: :model do
  subject(:incident) { build(:daily_record_incident) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:daily_record) }
  it { is_expected.to validate_presence_of(:occurred_at) }
  it { is_expected.to validate_presence_of(:description) }

  it 'uses the low/medium/high severity scale' do
    expect(incident).to define_enum_for(:severity)
      .with_values(low: 0, medium: 1, high: 2)
      .backed_by_column_of_type(:integer)
  end

  it 'has a unique client_uuid' do
    existing = create(:daily_record_incident)

    duplicate = build(:daily_record_incident, client_uuid: existing.client_uuid)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:client_uuid]).to be_present
  end

  it 'limits description to 10000 characters' do
    incident.description = 'a' * 10_001

    expect(incident).not_to be_valid
    expect(incident.errors[:description]).to be_present
  end

  it 'rejects an invalid severity' do
    incident.severity = :unknown

    expect(incident).not_to be_valid
    expect(incident.errors[:severity]).to be_present
  end
end
