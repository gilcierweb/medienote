require 'rails_helper'

RSpec.describe PendingRoundsNotificationJob do
  include ActionMailer::TestHelper

  let!(:shift) { create(:shift, name: 'Manhã', position: 0) }
  let!(:manager) { create(:user, :manager) }
  let!(:nurse) { create(:user, :nurse) }
  let!(:caregiver) { create(:user, :caregiver) }

  before { ActionMailer::Base.deliveries.clear }

  it 'emails managers and nurses about residents without a record in the shift' do
    create(:resident, full_name: 'Pendente Synthetic')
    create(:daily_record, resident: create(:resident, full_name: 'Registrado Synthetic'),
                          author: nurse, shift: shift, recorded_on: Date.current)

    expect { described_class.perform_now }.to change { ActionMailer::Base.deliveries.count }.by(2)

    recipients = ActionMailer::Base.deliveries.flat_map(&:to)
    expect(recipients).to contain_exactly(manager.email, nurse.email)
    expect(ActionMailer::Base.deliveries.first.text_part.body.decoded).to include('Pendente Synthetic')
    expect(ActionMailer::Base.deliveries.first.text_part.body.decoded).not_to include('Registrado Synthetic')
  end

  it 'sends nothing when every active resident has a record in the shift' do
    resident = create(:resident)
    create(:daily_record, resident: resident, author: nurse, shift: shift, recorded_on: Date.current)

    expect { described_class.perform_now }.not_to change { ActionMailer::Base.deliveries.count }
  end

  it 'still notifies when the only record belongs to another shift' do
    resident = create(:resident, full_name: 'Outro Turno Synthetic')
    other_shift = create(:shift, name: 'Tarde', position: 1)
    create(:daily_record, resident: resident, author: nurse, shift: other_shift, recorded_on: Date.current)

    expect { described_class.perform_now }.to change { ActionMailer::Base.deliveries.count }.by(2)
    expect(ActionMailer::Base.deliveries.first.text_part.body.decoded).to include('Outro Turno Synthetic')
  end
end
