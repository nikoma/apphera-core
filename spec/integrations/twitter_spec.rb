require "rails_helper"

RSpec.describe "X / Twitter API", :integration, type: :request do
  let!(:partner) { ApiPartner.create!(name: "P") }
  let(:account) { partner.accounts.create!(name: "Acme") }
  let(:auth) { { "Authorization" => "Bearer #{partner.token}" } }

  before do
    TwitterAppCredential.create!(api_partner_id: partner.id, consumer_key: "consumer", consumer_secret: "consumer-secret")
    account.twitter_credentials.create!(c_user_id: "u1", oauth_token: "tok", oauth_secret: "tok-secret")
  end

  it "posts with OAuth 1.0a to X API v2" do
    stub = stub_request(:post, "https://api.x.com/2/tweets")
      .with(body: { text: "Hello" }.to_json, headers: { "Authorization" => /OAuth .*oauth_consumer_key="consumer".*oauth_token="tok"/ })
      .to_return(status: 201, headers: { "Content-Type" => "application/json" }, body: { data: { id: "1", text: "Hello" } }.to_json)

    post "/api/v1/twitter/tweet", headers: auth, as: :json, params: { tweet: { body: "Hello", c_user_id: "u1" } }

    expect(stub).to have_been_requested
    expect(JSON.parse(response.body)).to eq("data" => { "id" => "1", "text" => "Hello" })
  end

  it "replies and retweets" do
    reply = stub_request(:post, "https://api.x.com/2/tweets")
      .with(body: { text: "Hi", reply: { in_reply_to_tweet_id: "99" } }.to_json)
      .to_return(status: 201, headers: { "Content-Type" => "application/json" }, body: { data: { id: "2" } }.to_json)
    post "/api/v1/twitter/tweet", headers: auth, as: :json, params: { tweet: { body: "Hi", c_user_id: "u1", in_reply_to: "99" } }
    expect(reply).to have_been_requested

    stub_request(:get, "https://api.x.com/2/users/me").to_return(headers: { "Content-Type" => "application/json" }, body: { data: { id: "42" } }.to_json)
    rt = stub_request(:post, "https://api.x.com/2/users/42/retweets").with(body: { tweet_id: "77" }.to_json)
      .to_return(headers: { "Content-Type" => "application/json" }, body: { data: { retweeted: true } }.to_json)
    post "/api/v1/twitter/tweet", headers: auth, as: :json, params: { tweet: { c_user_id: "u1", retweet_id: "77" } }
    expect(rt).to have_been_requested
  end

  it "reads the home timeline" do
    stub_request(:get, "https://api.x.com/2/users/me").to_return(headers: { "Content-Type" => "application/json" }, body: { data: { id: "42" } }.to_json)
    stub_request(:get, "https://api.x.com/2/users/42/timelines/reverse_chronological?max_results=100")
      .to_return(headers: { "Content-Type" => "application/json" }, body: { data: [{ id: "5", text: "t" }] }.to_json)

    get "/api/v1/twitter/timeline/u1", headers: auth
    expect(JSON.parse(response.body)["data"].first["id"]).to eq("5")
  end

  it "does not use another partner's user tokens" do
    other = ApiPartner.create!(name: "O").accounts.create!(name: "Other")
    other.twitter_credentials.create!(c_user_id: "victim", oauth_token: "x", oauth_secret: "y")
    post "/api/v1/twitter/tweet", headers: auth, as: :json, params: { tweet: { body: "pwn", c_user_id: "victim" } }
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "proxies stats from the ingestion service" do
    stub_request(:get, "http://twitter-ingest.test/tweets/followers_count").with(headers: { "apikey" => "ingest-key" })
      .to_return(body: { count: 12 }.to_json)
    get "/api/v1/twitter/followers_count", headers: auth
    expect(JSON.parse(response.body)).to eq("count" => 12)
  end

  it "searches stored tweets with Range-header pagination" do
    3.times { |i| Tweet.create!(id: i + 1, twitter_user_id: 7, body: { text: "fresh coffee #{i}" }, created_at: 1.day.ago) }
    Tweet.create!(id: 10, twitter_user_id: 7, body: { text: "tea only" }, created_at: 1.day.ago)

    get "/api/v1/twitter/search/fresh%20coffee", headers: auth.merge("Range-Unit" => "items", "Range" => "0-1")

    expect(response).to have_http_status(:partial_content)
    expect(response.headers["Content-Range"]).to eq("0-1/3")
    expect(response.headers["Link"]).to include('rel="next"')
    expect(JSON.parse(response.body).size).to eq(2)
  end

  it "rejects SQL in search terms" do
    get "/api/v1/twitter/search/x');DROP%20TABLE%20tweets;--", headers: auth
    expect(response).to have_http_status(:ok)
    expect(Tweet.table_exists?).to be(true)
  end

  it "manages app and user credentials" do
    get "/api/v1/twitter/app/credentials", headers: auth
    expect(JSON.parse(response.body)["consumer_key"]).to eq("consumer")

    get "/api/v1/twitter/credentials/#{account.id}", headers: auth
    expect(JSON.parse(response.body).map { _1["c_user_id"] }).to eq(["u1"])

    delete "/api/v1/twitter/credentials/#{account.id}/u1", headers: auth
    expect(account.twitter_credentials.count).to eq(0)
  end
end
