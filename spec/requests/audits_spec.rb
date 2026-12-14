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
      resident = create(:resident)
      20.times { |index| resident.update!(room_number: index.to_s) }
      get audits_path

      expect(response.body).to include('turbo-frame id="audits_results"')
      expect(response.body).to include('data-turbo-frame="audits_results"')
      expect(response.body).to include('data-turbo-action="advance"')
      expect(Nokogiri::HTML(response.body).css('nav.pagy a[data-turbo-frame="audits_results"]')).not_to be_empty
      expect(Nokogiri::HTML(response.body).css('a[data-turbo-frame="_top"]')).not_to be_empty
    end

    it "translates the resource names in the table and filter" do
      sign_in admin
      create(:resident)

      get audits_path

      labels = Nokogiri::HTML(response.body).css('select[name="resource"] option').map(&:text)
      expect(labels).to include('Residente')
      expect(labels).not_to include('Resident')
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

    it "links the audited resident and translates the changed attributes" do
      sign_in admin
      resident = create(:resident)
      resident.update!(room_number: '404')

      get audit_path(resident.audits.last)

      expect(response.body).to include(resident.full_name)
      expect(response.body).to include(resident_path(resident))
      expect(response.body).to include('Quarto')
    end
  end
end
