require 'rails_helper'

# == Schema Information
#
# Table name: daily_records
#
#  id                  :bigint           not null, primary key
#  appetite_status     :integer          default("not_observed"), not null
#  client_completed_at :datetime
#  client_created_at   :datetime
#  client_uuid         :uuid             not null
#  completed_at        :datetime
#  diaper_count        :integer
#  elimination_status  :integer          default("not_observed"), not null
#  general_notes       :text
#  hydration_status    :integer          default("not_observed"), not null
#  hygiene_status      :integer          default("not_observed"), not null
#  incident_notes      :text
#  lock_version        :integer          default(0), not null
#  mood_status         :integer          default("not_observed"), not null
#  recorded_on         :date             not null
#  reopen_reason       :text
#  reopened_at         :datetime
#  sleep_status        :integer          default("not_observed"), not null
#  status              :integer          default("draft"), not null
#  synced_at           :datetime
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  author_id           :bigint           not null
#  reopened_by_id      :bigint
#  resident_id         :bigint           not null
#  shift_id            :bigint           not null
#
# Indexes
#
#  idx_on_resident_id_recorded_on_shift_id_bd1d977eb8  (resident_id,recorded_on,shift_id) UNIQUE
#  index_daily_records_on_author_id                    (author_id)
#  index_daily_records_on_client_uuid                  (client_uuid) UNIQUE
#  index_daily_records_on_reopened_by_id               (reopened_by_id)
#  index_daily_records_on_resident_id                  (resident_id)
#  index_daily_records_on_shift_id                     (shift_id)
#
# Foreign Keys
#
#  fk_rails_...  (author_id => users.id) ON DELETE => restrict
#  fk_rails_...  (reopened_by_id => users.id) ON DELETE => restrict
#  fk_rails_...  (resident_id => residents.id) ON DELETE => restrict
#  fk_rails_...  (shift_id => shifts.id) ON DELETE => restrict
#
RSpec.describe DailyRecord, type: :model do
  subject(:daily_record) { build(:daily_record) }

  it { is_expected.to be_valid }
  it { is_expected.to belong_to(:resident) }
  it { is_expected.to belong_to(:author).class_name('User') }
  it { is_expected.to belong_to(:shift) }
  it { is_expected.to have_many(:daily_record_incidents).dependent(:restrict_with_error) }

  it 'requires a shift' do
    record = build(:daily_record, shift: nil)

    expect(record).not_to be_valid
    expect(record.errors[:shift]).to be_present
  end

  it 'enforces the shift at the database level' do
    column = ActiveRecord::Base.connection.columns(:daily_records).find { |candidate| candidate.name == 'shift_id' }

    expect(column.null).to be(false)
  end

  describe 'enums' do
    it do
      expect(daily_record).to define_enum_for(:status)
        .with_values(draft: 0, completed: 1)
        .backed_by_column_of_type(:integer)
    end

    {
      appetite_status: { not_observed: 0, good: 1, reduced: 2, poor: 3 },
      hydration_status: { not_observed: 0, adequate: 1, reduced: 2 },
      hygiene_status: { not_observed: 0, performed: 1, partial: 2, not_performed: 3 },
      sleep_status: { not_observed: 0, restful: 1, interrupted: 2, sleepless: 3 },
      mood_status: { not_observed: 0, calm: 1, anxious: 2, agitated: 3, sad: 4 },
      elimination_status: { not_observed: 0, normal: 1, altered: 2 }
    }.each do |attribute, values|
      it "maps #{attribute} to #{values.keys.join(', ')}" do
        expect(daily_record).to define_enum_for(attribute)
          .with_values(values)
          .with_prefix(attribute.to_s.sub(/_status\z/, '').to_sym)
          .backed_by_column_of_type(:integer)
      end
    end
  end

  it 'stores every enum column as smallint' do
    enum_columns = %w[status appetite_status hydration_status hygiene_status
                      sleep_status mood_status elimination_status]
    columns = ActiveRecord::Base.connection.columns(:daily_records).select { |column| enum_columns.include?(column.name) }

    expect(columns.map(&:sql_type).uniq).to eq([ 'smallint' ])
  end

  it 'defaults every check to not_observed' do
    record = described_class.new

    %i[appetite_status hydration_status hygiene_status sleep_status mood_status elimination_status].each do |attribute|
      expect(record.public_send(attribute)).to eq('not_observed')
    end
  end

  it 'is unique per resident and recorded_on' do
    existing = create(:daily_record)

    duplicate = build(:daily_record, resident: existing.resident, recorded_on: existing.recorded_on)

    expect(duplicate).not_to be_valid
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it 'generates client_uuid before validation' do
    record = build(:daily_record, client_uuid: nil)

    record.valid?

    expect(record.client_uuid).to be_present
  end

  describe 'diaper_count' do
    it 'accepts blank' do
      daily_record.diaper_count = nil
      expect(daily_record).to be_valid
    end

    it 'accepts zero and positive integers' do
      daily_record.diaper_count = 0
      expect(daily_record).to be_valid

      daily_record.diaper_count = 5
      expect(daily_record).to be_valid
    end

    it 'rejects negatives' do
      daily_record.diaper_count = -1
      expect(daily_record).not_to be_valid
      expect(daily_record.errors[:diaper_count]).to be_present
    end

    it 'rejects decimals' do
      daily_record.diaper_count = 1.5
      expect(daily_record).not_to be_valid
      expect(daily_record.errors[:diaper_count]).to be_present
    end
  end

  it 'limits general_notes to 10000 characters' do
    daily_record.general_notes = 'a' * 10_001

    expect(daily_record).not_to be_valid
    expect(daily_record.errors[:general_notes]).to be_present
  end

  it 'stores blank notes as nil' do
    daily_record.general_notes = '  '
    daily_record.incident_notes = ''
    daily_record.save!

    expect(daily_record.reload.general_notes).to be_nil
    expect(daily_record.incident_notes).to be_nil
  end

  describe 'completion' do
    it 'requires completed_at when completed' do
      daily_record.status = :completed
      daily_record.completed_at = nil

      expect(daily_record).not_to be_valid
      expect(daily_record.errors[:completed_at]).to be_present
    end

    it 'forbids completed_at while draft' do
      daily_record.status = :draft
      daily_record.completed_at = Time.current

      expect(daily_record).not_to be_valid
    end

    it 'fills completed_at when completing' do
      daily_record.save!
      daily_record.complete!

      expect(daily_record).to be_completed
      expect(daily_record.completed_at).to be_present
    end

    it 'is enforced by a database constraint' do
      daily_record.save!

      expect { daily_record.update_columns(status: 1, completed_at: nil) }
        .to raise_error(ActiveRecord::StatementInvalid)
    end
  end

  describe 'audit comment' do
    it 'does not require a comment to complete a draft' do
      record = create(:daily_record)

      expect { record.complete! }.not_to raise_error
    end

    it 'requires a comment when a completed record changes' do
      record = create(:daily_record, :completed)
      record.general_notes = 'Changed after completion'

      expect(record).not_to be_valid
      expect(record.errors[:audit_comment]).to be_present
    end

    it 'accepts a change to a completed record with a comment' do
      record = create(:daily_record, :completed)
      record.audit_comment = 'Correção solicitada'

      expect(record.update(general_notes: 'Corrected')).to be(true)
      expect(record.audits.last.comment).to eq('Correção solicitada')
    end
  end

  describe '#offline_values' do
    it 'includes the incident notes stored on the record' do
      record = create(:daily_record, incident_notes: 'Queda registrada por texto')

      expect(record.offline_values[:incident_notes]).to eq('Queda registrada por texto')
    end
  end

  describe 'shift uniqueness' do
    it 'allows one record per resident and day in different shifts' do
      resident = create(:resident)
      recorded_on = Date.new(2026, 12, 13)
      morning = create(:shift, name: 'Manhã', position: 0)
      afternoon = create(:shift, name: 'Tarde', position: 1)
      create(:daily_record, resident: resident, shift: morning, recorded_on: recorded_on)

      expect(build(:daily_record, resident: resident, shift: afternoon, recorded_on: recorded_on)).to be_valid
    end

    it 'does not allow two records for the same resident, day and shift' do
      resident = create(:resident)
      recorded_on = Date.new(2026, 12, 13)
      shift = create(:shift, name: 'Manhã')
      create(:daily_record, resident: resident, shift: shift, recorded_on: recorded_on)

      duplicate = build(:daily_record, resident: resident, shift: shift, recorded_on: recorded_on)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:resident_id]).to be_present
    end
  end
end
