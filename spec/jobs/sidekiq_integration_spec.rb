require 'rails_helper'
require 'sidekiq/testing'

RSpec.describe 'Sidekiq integration' do
  around do |example|
    original_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :sidekiq
    example.run
  ensure
    ActiveJob::Base.queue_adapter = original_adapter
  end

  let(:report_export) { create(:report_export) }

  it 'keeps the job in the fake queue' do
    Sidekiq::Testing.fake! do
      expect { MonthlyReportPdfJob.perform_later(report_export.id) }
        .to change { Sidekiq::Queues['default'].size }.by(1)
    end
  end

  it 'runs the job inline' do
    allow(FerrumPdf).to receive(:render_pdf).and_return('%PDF inline')

    Sidekiq::Testing.inline! do
      MonthlyReportPdfJob.perform_later(report_export.id)
    end

    expect(report_export.reload).to be_completed
  end
end
