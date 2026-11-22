require "rails_helper"

RSpec.describe "API v1", type: :request do
  let!(:partner) { ApiPartner.create!(name: "Partner") }
  let(:auth) { { "Authorization" => "Bearer #{partner.token}" } }
  let(:category) { Category.create!(name: "Cafe") }
  let(:country) { CountryCodes.create!(name: "Austria") }

  it "rejects requests without a token" do
    get "/api/v1/accounts"
    expect(response).to have_http_status(:unauthorized)
  end

  it "rejects an invalid token" do
    get "/api/v1/accounts", headers: { "Authorization" => "Bearer nope" }
    expect(response).to have_http_status(:unauthorized)
  end

  it "creates and lists accounts" do
    post "/api/v1/accounts", params: { account: { name: "Acme", city: "Vienna" } }, headers: auth, as: :json
    expect(response).to have_http_status(:ok)
    account = Account.find(json)
    expect(account.api_partner_id).to eq(partner.id)

    get "/api/v1/accounts", headers: auth
    expect(response).to have_http_status(:ok)
    expect(json.map { |a| a["id"] }).to include(account.id)
  end

  it "accepts the token as a query parameter too" do
    get "/api/v1/accounts", params: { token: partner.token }
    expect(response).to have_http_status(:ok)
  end

  it "does not expose other partners' accounts" do
    other = ApiPartner.create!(name: "Other").accounts.create!(name: "Secret")
    patch "/api/v1/accounts/#{other.id}", params: { account: { name: "Hacked" } }, headers: auth, as: :json
    expect(response).to have_http_status(:not_found)
    expect(other.reload.name).to eq("Secret")
  end

  it "creates organizations and campaigns for an account" do
    account = partner.accounts.create!(name: "Acme")

    post "/api/v1/organizations/create/#{account.id}", headers: auth, as: :json, params: {
      organization: { name: "Cafe Central", street: "Herrengasse 14", city: "Vienna", postalcode: "1010",
                      category_id: category.id, country_code_id: country.id }
    }
    expect(response).to have_http_status(:ok)
    expect(account.organizations.pluck(:name)).to eq(["Cafe Central"])

    post "/api/v1/campaigns/#{account.id}", params: { campaign: { name: "Launch" } }, headers: auth, as: :json
    expect(json).to eq(true)
    get "/api/v1/campaigns/#{account.id}", headers: auth
    expect(response).to have_http_status(:ok)
    expect(account.campaigns.pluck(:name)).to eq(["Launch"])
  end

  it "creates keywords and skips integrations that are not available" do
    account = partner.accounts.create!(name: "Acme")
    post "/api/v1/keywords/#{account.id}", headers: auth, as: :json,
         params: { keyword: { name: "Coffee", markets: ["en-US"], tracks: %w[facebook search youtube instagram] } }
    expect(response).to have_http_status(:ok)
    expect(Keyword.find_by(name: "coffee").accounts).to include(account)
  end
end
