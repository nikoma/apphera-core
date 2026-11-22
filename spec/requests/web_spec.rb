require "rails_helper"

RSpec.describe "Web app", type: :request do
  it "responds to the health check" do
    get "/up"
    expect(response).to have_http_status(:ok)
  end

  it "redirects anonymous visitors to sign in" do
    get "/"
    expect(response).to redirect_to(new_user_session_path)
  end

  %w[/users/sign_in /users/sign_up /users/password/new /privacy /admin/login].each do |path|
    it "renders #{path}" do
      get path
      expect(response).to have_http_status(:ok)
    end
  end

  it "signs a user up" do
    expect {
      post user_registration_path, params: { user: { email: "new@example.com", password: "secret123", password_confirmation: "secret123" } }
    }.to change(User, :count).by(1)
  end

  it "signs a user in and shows the dashboard" do
    user = create(:user)
    post user_session_path, params: { user: { email: user.email, password: "foobar123" } }
    expect(response).to redirect_to(dashboard_url)
    get dashboard_path
    expect(response).to have_http_status(:ok)
  end

  describe "OAuth sign in" do
    before do
      OmniAuth.config.test_mode = true
      OmniAuth.config.mock_auth[:google_oauth2] =
        OmniAuth::AuthHash.new(provider: "google_oauth2", uid: "123", info: { email: "oauth@example.com" })
    end
    after { OmniAuth.config.test_mode = false }

    it "does not start OAuth on GET (CVE-2015-9284)" do
      get "/users/auth/google_oauth2"
      expect(response).to have_http_status(:not_found)
    end

    it "creates and signs in the user on callback" do
      post "/users/auth/google_oauth2"
      expect(response).to redirect_to("/users/auth/google_oauth2/callback")
      expect { follow_redirect! }.to change(User, :count).by(1)
      expect(response).to redirect_to(dashboard_url)
      expect(User.last).to have_attributes(email: "oauth@example.com", provider: "google_oauth2", uid: "123")
    end
  end

  describe "admin" do
    let(:admin) { AdminUser.create!(email: "admin@example.com", password: "secret123", password_confirmation: "secret123") }

    before { sign_in admin, scope: :admin_user }

    %w[/admin /admin/organizations /admin/campaigns /admin/keywords /admin/rankings /admin/admin_users].each do |path|
      it "renders #{path}" do
        get path
        expect(response).to have_http_status(:ok)
      end
    end

    it "lets admins reach the Sidekiq dashboard" do
      get "/admin/sidekiq"
      expect(response).to have_http_status(:ok)
    end
  end

  it "keeps the Sidekiq dashboard private" do
    get "/admin/sidekiq"
    expect(response).to have_http_status(:not_found).or have_http_status(:redirect)
  end
end
