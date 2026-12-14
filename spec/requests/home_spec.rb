require 'rails_helper'

RSpec.describe "Homes", type: :request do
  describe "GET /index" do
    it "returns http success" do
      get "/home/index"
      expect(response).to have_http_status(:success)
    end

    it "shows the DPO contact when configured" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with('DPO_EMAIL').and_return('dpo@instituicao.test')

      get root_path

      expect(response.body).to include('dpo@instituicao.test')
      expect(response.body).to include('Encarregado (DPO):')
    end

    it "shows the DPO phone and hours when configured" do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with('DPO_EMAIL').and_return(nil)
      allow(ENV).to receive(:[]).with('DPO_PHONE').and_return('(11) 99999-0000')
      allow(ENV).to receive(:[]).with('DPO_HOURS').and_return('dias úteis, 9h-17h')

      get root_path

      expect(response.body).to include('(11) 99999-0000')
      expect(response.body).to include('tel:11999990000')
      expect(response.body).to include('dias úteis, 9h-17h')
    end
  end

  describe "GET /show" do
    it "returns http success" do
      get "/home/show"
      expect(response).to have_http_status(:success)
    end
  end
end
