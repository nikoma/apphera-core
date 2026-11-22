# Fake credentials for integration specs (all HTTP is stubbed with WebMock).
module IntegrationEnv
  VARS = {
    "BRAVE_SEARCH_API_KEY" => "brave-key", "FOURSQUARE_SERVICE_KEY" => "fsq-key", "YOUTUBE_API_KEY" => "yt-key",
    "INSTAGRAM_BUSINESS_ACCOUNT_ID" => "17841400000", "INSTAGRAM_ACCESS_TOKEN" => "ig-token",
    "FACEBOOK_APP_ID" => "app-id", "FACEBOOK_APP_SECRET" => "app-secret", "YELP_API_KEY" => "yelp-key",
    "APPHERA_TWITTER_API" => "http://twitter-ingest.test", "APPHERA_TWITTER_API_KEY" => "ingest-key",
    "SENTIMENT_CLASSIFIER_REDIS_URL" => "#{ENV.fetch("REDIS_URL", "redis://localhost:6379/0").sub(%r{/\d+\z}, "")}/14",
    "BEHAVIOR_CLASSIFIER_REDIS_URL" => "#{ENV.fetch("REDIS_URL", "redis://localhost:6379/0").sub(%r{/\d+\z}, "")}/15"
  }.freeze

  def self.included(base)
    base.around do |example|
      saved = VARS.keys.to_h { |k| [k, ENV[k]] }
      VARS.each { |k, v| ENV[k] = v }
      example.run
    ensure
      saved.each { |k, v| ENV[k] = v }
    end
  end
end

RSpec.configure { |c| c.include IntegrationEnv, :integration }
