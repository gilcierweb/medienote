require 'rails_helper'

RSpec.describe 'ReportExports', type: :request do
  let(:resident) { create(:resident, full_name: 'Maria Relatorio') }
  let(:month) { Date.new(2026, 11, 1) }
  let(:manager) { create(:user, :manager) }
  let(:nurse) { create(:user, :nurse) }
  let(:pdf_content) { '%PDF-1.4 exportado' }
  let(:export_params) { { report_export: { resident_id: resident.public_uuid, month: '2026-11' } } }

  def completed_export
    create(:report_export, resident: resident, month: month).tap do |report_export|
      report_export.pdf.attach(io: StringIO.new(pdf_content), filename: 'relatorio.pdf', content_type: 'application/pdf')
      report_export.completed!
    end
  end

  describe 'POST /report_exports' do
    it 'redirects anonymous visitors to sign in' do
      post report_exports_path, params: export_params

      expect(response).to redirect_to(new_user_session_path)
      expect(ReportExport.count).to eq(0)
    end

    it 'forbids a nurse from requesting an export' do
      sign_in nurse

      expect do
        post report_exports_path, params: export_params
      end.not_to change(ReportExport, :count)

      expect(response).to redirect_to(root_path)
    end

    it 'creates a pending export for the requested month and enqueues the job for a manager' do
      sign_in manager

      expect do
        post report_exports_path, params: export_params
      end.to change(ReportExport, :count).by(1)
        .and have_enqueued_job(MonthlyReportPdfJob)

      report_export = ReportExport.last
      expect(report_export).to be_pending
      expect(report_export.requested_by).to eq(manager)
      expect(report_export.resident).to eq(resident)
      expect(report_export.month).to eq(month)
      expect(response).to redirect_to(report_export_path(report_export))
    end

    it 'marks the export failed when the queue is unavailable' do
      sign_in manager
      allow(MonthlyReportPdfJob).to receive(:perform_later).and_raise(Redis::CannotConnectError)

      post report_exports_path, params: export_params

      report_export = ReportExport.last
      expect(report_export).to be_failed
      expect(report_export.error_code).to eq('queue_unavailable')
      expect(response).to redirect_to(report_export_path(report_export))
      expect(flash[:alert]).to include('fila')
    end

    it 'falls back to the current month for an invalid month' do
      sign_in manager

      post report_exports_path, params: { report_export: { resident_id: resident.public_uuid, month: 'invalido' } }

      expect(ReportExport.last.month).to eq(Date.current.beginning_of_month)
    end

    it 'lets an admin request an export' do
      sign_in create(:user, :admin)

      expect do
        post report_exports_path, params: export_params
      end.to change(ReportExport, :count).by(1)
    end

    it 'does not create a second export for the same resident and month' do
      sign_in manager
      create(:report_export, resident: resident, month: month)

      expect do
        post report_exports_path, params: export_params
      end.not_to change(ReportExport, :count)

      expect(response).to redirect_to(resident_path(resident))
      expect(flash[:alert]).to be_present
    end
  end

  describe 'GET /report_exports/:id' do
    it 'shows the polling frame while the export is pending' do
      sign_in manager
      report_export = create(:report_export, resident: resident, month: month)

      get report_export_path(report_export)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('turbo-frame')
      expect(response.body).to include('poll')
      expect(response.body).to include('Preparando')
    end

    it 'shows a generic failure message with a retry option' do
      sign_in manager
      report_export = create(:report_export, resident: resident, month: month, status: :failed, error_code: 'chrome_unavailable')

      get report_export_path(report_export)

      expect(response.body).to include('indispon')
      expect(response.body).not_to include('chrome_unavailable')
      expect(response.body).to include('Tentar novamente')
    end

    it 'forbids a caregiver from reading an export' do
      sign_in create(:user, :caregiver)
      report_export = create(:report_export, resident: resident, month: month)

      get report_export_path(report_export)

      expect(response).to redirect_to(root_path)
    end

    it 'lets the download escape the Turbo frame' do
      sign_in manager
      report_export = completed_export

      get report_export_path(report_export)

      expect(response.body).to include('data-turbo="false"')
    end

    it 'lets the retry escape the Turbo frame' do
      sign_in manager
      report_export = create(:report_export, resident: resident, month: month, status: :failed, error_code: 'chrome_unavailable')

      get report_export_path(report_export)

      expect(response.body).to include('data-turbo-frame="_top"')
    end
  end

  describe 'GET /report_exports/:id.pdf' do
    it 'delivers the authorized PDF without caching' do
      sign_in manager
      report_export = completed_export

      get report_export_path(report_export, format: :pdf)

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq('application/pdf')
      expect(response.body).to eq(pdf_content)
      expect(response.headers['Cache-Control']).to eq('private, no-store')
      expect(response.headers['Content-Disposition']).to include('attachment')
    end

    it 'forbids a nurse from downloading the PDF' do
      sign_in nurse
      report_export = completed_export

      get report_export_path(report_export, format: :pdf)

      expect(response).to redirect_to(root_path)
      expect(response.body).not_to include(pdf_content)
    end

    it 'returns not found when the PDF is not ready' do
      sign_in manager
      report_export = create(:report_export, resident: resident, month: month)

      get report_export_path(report_export, format: :pdf)

      expect(response).to have_http_status(:not_found)
      expect(response.body).not_to include(pdf_content)
    end

    it 'returns not found when the export is completed but the PDF is gone' do
      sign_in manager
      report_export = create(:report_export, resident: resident, month: month, status: :completed)

      get report_export_path(report_export, format: :pdf)

      expect(response).to have_http_status(:not_found)
    end
  end
end
