require "rails_helper"

RSpec.describe "Facebook integration (Graph API via Koala)", :integration do
  let!(:partner) { ApiPartner.create!(name: "P") }
  let(:account) { partner.accounts.create!(name: "Acme") }
  let(:auth) { { "Authorization" => "Bearer #{partner.token}" } }
  let!(:page) do
    FacebookPageCredential.create!(account_id: account.id, fb_id: "555", name: "Acme Page", access_token: "page-token", perms: ["CREATE_CONTENT"])
  end
  let(:graph) { %r{https://graph.facebook.com/v26.0} }

  describe "workers" do
    it "publishes a page post with message and link to /feed using the Page token" do
      post = FacebookPagePost.create!(api_partner_id: partner.id, account_id: account.id, page_id: "555", body: "Hello", link: "https://acme.test")
      stub = stub_request(:post, "https://graph.facebook.com/v26.0/555/feed")
        .with(body: hash_including("message" => "Hello", "link" => "https://acme.test", "access_token" => "page-token"))
        .to_return(body: { id: "555_1" }.to_json)

      FacebookPagePostWorker.new.perform(post.id)
      expect(stub).to have_been_requested
    end

    it "publishes picture-only posts as photos" do
      post = FacebookPagePost.create!(api_partner_id: partner.id, account_id: account.id, page_id: "555", body: "Look", picture: "https://acme.test/a.jpg")
      stub = stub_request(:post, "https://graph.facebook.com/v26.0/555/photos")
        .with(body: hash_including("url" => "https://acme.test/a.jpg", "caption" => "Look"))
        .to_return(body: { id: "1", post_id: "555_2" }.to_json)

      FacebookPagePostWorker.new.perform(post.id)
      expect(stub).to have_been_requested
    end

    it "stores Page credentials for every Page a user manages" do
      user = account.facebook_credentials.create!(c_user_id: "u1", access_token: "user-token")
      stub_request(:get, %r{v26.0/me/accounts}).with(query: hash_including("access_token" => "user-token"))
        .to_return(body: { data: [{ id: "777", name: "Second Page", category: "Cafe", access_token: "p2", tasks: ["MODERATE"] }] }.to_json)

      FacebookPagesCredentialsWorker.new.perform(account.id, "user-token", "u1")

      credential = FacebookPageCredential.find_by(fb_id: "777")
      expect(credential).to have_attributes(name: "Second Page", access_token: "p2", account_id: account.id, perms: ["MODERATE"])
      expect(credential.facebook_credentials).to eq([user])
    end

    it "searches Pages for a keyword and scores sentiment" do
      Sentiment.create!(word: "best", language: "en", value: 1.0)
      keyword = Keyword.create!(name: "coffee")
      stub_request(:get, %r{v26.0/pages/search}).with(query: hash_including("q" => "coffee"))
        .to_return(body: { data: [{ id: "1", name: "Best Coffee" }] }.to_json)

      FacebookSearchWorker.new.perform(keyword.id)
      expect(FacebookItem.last).to have_attributes(keyword_id: keyword.id, sentiment: 1.0)
    end
  end

  describe "API", type: :request do
    it "exchanges a short-lived token and stores user credentials" do
      stub_request(:post, "https://graph.facebook.com/v26.0/oauth/access_token")
        .with(body: hash_including("grant_type" => "fb_exchange_token", "fb_exchange_token" => "short", "client_id" => "a"))
        .to_return(body: { access_token: "long-lived", token_type: "bearer", expires_in: 5_183_944 }.to_json)

      post "/api/v1/facebook/users/credentials", headers: auth, as: :json,
           params: { facebook_credential: { account_id: account.id, c_user_id: "u9", user_access_token: "short", app_id: "a", app_secret: "s" } }

      expect(response).to have_http_status(:ok)
      expect(account.facebook_credentials.find_by(c_user_id: "u9").access_token).to eq("long-lived")
    end

    it "schedules future page posts" do
      at = 2.days.from_now.change(usec: 0)
      post "/api/v1/facebook/pages/post", headers: auth, as: :json,
           params: { facebook_page_post: { account_id: account.id, page_id: "555", body: "Later", post_date: at.iso8601 } }

      job = FacebookPagePostWorker.jobs.last
      expect(job["at"]).to be_within(1).of(at.to_f)
    end

    it "deletes posts, comments and replies through the Page token" do
      del = stub_request(:post, "https://graph.facebook.com/v26.0/555_1")
        .with(body: hash_including("method" => "delete", "access_token" => "page-token")).to_return(body: { success: true }.to_json)
      delete "/api/v1/facebook/pages/posts/#{account.id}/555/555_1", headers: auth
      expect(del).to have_been_requested

      stub_request(:get, %r{v26.0/c1\?}).to_return(body: { id: "c1", can_comment: true }.to_json)
      reply = stub_request(:post, %r{v26.0/c1/comments}).with(body: hash_including("message" => "Thanks!"))
        .to_return(body: { id: "c2" }.to_json)
      post "/api/v1/facebook/pages/comments/reply", headers: auth, as: :json,
           params: { facebook_comment_reply: { account_id: account.id, fb_id: "555", comment_id: "c1", body: "Thanks!" } }
      expect(reply).to have_been_requested
    end

    it "surfaces Graph API errors as 502" do
      stub_request(:get, %r{v26.0/me/feed}).to_return(status: 400, body: { error: { message: "Invalid token", type: "OAuthException", code: 190 } }.to_json)
      get "/api/v1/facebook/pages/read_wall/#{account.id}/555", headers: auth
      expect(response).to have_http_status(:bad_gateway)
      expect(JSON.parse(response.body)["error"]).to eq("Invalid token")
    end

    it "cannot use another partner's pages" do
      other = ApiPartner.create!(name: "O").accounts.create!(name: "Other")
      get "/api/v1/facebook/pages/credentials/#{other.id}", headers: auth
      expect(response).to have_http_status(:not_found)
    end
  end
end
