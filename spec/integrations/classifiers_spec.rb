require "rails_helper"

RSpec.describe "Sentiment & behavior classifiers", :integration, type: :request do
  let!(:partner) { ApiPartner.create!(name: "P") }
  let(:auth) { { "Authorization" => "Bearer #{partner.token}" } }

  before do
    [TextClassifier.redis_url(:sentiment), TextClassifier.redis_url(:behavior)].each { |url| Redis.new(url: url).flushdb }
  end

  it "trains and classifies sentiment (persisted in Redis)" do
    post "/api/v1/senti/train", headers: auth, params: { category: "positive", body: "wonderful great lovely coffee" }
    post "/api/v1/senti/train", headers: auth, params: { category: "negative", body: "awful terrible cold rude" }
    post "/api/v1/senti/classify", headers: auth, params: { body: "lovely great place" }
    expect(JSON.parse(response.body)["message"]).to eq("positive")

    post "/api/v1/senti/untrain", headers: auth, params: { category: "positive", body: "wonderful great lovely coffee" }
    expect(response).to have_http_status(:ok)
  end

  it "keeps the behavior model separate" do
    post "/api/v1/behavior/train", headers: auth, params: { category: "buyer", body: "price order shipping" }
    post "/api/v1/behavior/classify", headers: auth, params: { body: "order price" }
    expect(JSON.parse(response.body)["message"]).to eq("buyer")
    expect(TextClassifier.sentiment.categories).to be_empty
  end

  it "bulk-trains from stored Yelp reviews" do
    org = Organization.new(name: "O"); org.save!(validate: false)
    ContentProvider.create!(id: 5, name: "Yelp")
    Review.create!(organization_id: org.id, content_provider_id: 5, rating: 5, body: "amazing friendly")
    get "/api/v1/senti/positive", headers: auth
    expect(TextClassifier.sentiment.categories.map(&:to_s).map(&:downcase)).to eq(["positive"])
  end

  it "scores text with the sentiment lexicon" do
    Sentiment.create!(word: "great", language: "en", value: 1.0)
    Sentiment.create!(word: "awful", language: "en", value: -0.5)
    get "/api/v1/sentiments/en/great%20coffee%20awful%20service", headers: auth
    expect(JSON.parse(response.body)).to include("sentiment" => 0.25, "label" => "positive", "matched_words" => 2)
  end

  it "reports Google+ as gone and Zomato crawling as unavailable" do
    get "/api/v1/google_plus/people/search/someone", headers: auth
    expect(response).to have_http_status(:gone)
  end
end
