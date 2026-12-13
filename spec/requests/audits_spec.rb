require 'rails_helper'

RSpec.describe "Audits", type: :request do
  let(:admin) { create(:user, :admin) }

  describe "GET /index" do
    it "returns http success" do
      sign_in admin
      get audits_path
      expect(response).to have_http_status(:success)
    end

    it "scopes filtering and pagination to the results frame" do
      sign_in admin
      get audits_path

      expect(response.body).to include('turbo-frame id="audits_results"')
      expect(response.body).to include('data-turbo-frame="audits_results"')
      expect(response.body).to include('data-turbo-action="advance"')
    end
  end

  describe "GET /show" do
    it "returns http success" do
      sign_in admin
      resident = create(:resident)
      resident.update!(room_number: '404')
      get audit_path(resident.audits.last)
      expect(response).to have_http_status(:success)
    end
  end
end
