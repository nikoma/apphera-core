# Facebook / Instagram Graph API client.
Koala.configure do |config|
  config.api_version = ENV.fetch("FACEBOOK_GRAPH_API_VERSION", "v26.0")
  config.app_id = ENV["FACEBOOK_APP_ID"]
  config.app_secret = ENV["FACEBOOK_APP_SECRET"]
end
