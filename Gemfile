source "https://rubygems.org"

ruby ">= 3.2"

gem "rails", "~> 8.0.0"
gem "pg", "~> 1.5"
gem "json", "~> 2.10" # json 3.x drops options ActiveSupport 8.0 still passes
gem "puma", ">= 6"
gem "bootsnap", require: false

# Assets (classic Sprockets pipeline)
gem "sprockets-rails"
gem "sassc-rails"
gem "terser"
gem "bootstrap-sass", "~> 3.4"
gem "font-awesome-rails"
gem "jquery-rails"
gem "turbolinks"
gem "summernote-rails"
gem "jquery-validation-rails"
gem "nested_form"
gem "local_time"
gem "chartkick"
gem "groupdate"

# Admin
gem "activeadmin", "~> 3.3"
gem "active_skin"
gem "inherited_resources"

# Auth
gem "devise", "~> 4.9"
gem "devise_invitable", "~> 2.0"
gem "devise-token_authenticatable"
gem "omniauth", "~> 2.1"
gem "omniauth-rails_csrf_protection"
gem "omniauth-facebook"
gem "omniauth-google-oauth2"
gem "omniauth-twitter"
gem "omniauth-entra-id"

# Background jobs
gem "redis", "~> 5.0"
gem "sidekiq", "~> 7.3"
gem "connection_pool", "~> 2.5" # sidekiq 7.3 is not compatible with connection_pool 3
gem "sidekiq-cron", "~> 2.0"

# API / views
gem "active_model_serializers", "~> 0.10"
gem "rabl"
gem "kaminari"
gem "breadcrumbs_on_rails"
gem "decent_exposure"

# Data / crawling
gem "httparty"
gem "rest-client"
gem "feedjira"
gem "mechanize"
gem "nokogiri"
gem "pg_search"
gem "paper_trail"
gem "friendly_id", "~> 5.5"
gem "geocoder"
gem "carrierwave", "~> 3.0"
gem "mini_magick"

# Social / search integrations
gem "koala", "~> 3.8"                    # Facebook + Instagram Graph API
gem "x", "~> 0.19"                       # X (Twitter) API v2
gem "google-apis-youtube_v3"             # YouTube Data API v3
gem "classifier-reborn", "~> 2.3"        # Bayesian sentiment/behavior classifiers (Redis-backed)

gem "exception_notification"

gem "tzinfo-data", platforms: %i[windows jruby]

group :development, :test do
  gem "dotenv"
  gem "debug", platforms: %i[mri windows]
  gem "rspec-rails"
  gem "factory_bot_rails"
end

group :test do
  gem "webmock"
end

group :development do
  gem "letter_opener"
end
