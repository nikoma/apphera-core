require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.action_controller.perform_caching = true

  config.public_file_server.enabled = ENV.fetch("RAILS_SERVE_STATIC_FILES", "true") == "true"
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }
  config.assets.js_compressor = :terser
  config.assets.compile = false

  config.assume_ssl = ENV.fetch("RAILS_ASSUME_SSL", "true") == "true"
  config.force_ssl = ENV.fetch("RAILS_FORCE_SSL", "true") == "true"
  config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  config.log_tags = [:request_id]
  config.logger = ActiveSupport::TaggedLogging.logger(STDOUT)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.silence_healthcheck_path = "/up"
  config.active_support.report_deprecations = false

  config.cache_store = :redis_cache_store, { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/1") }

  config.i18n.fallbacks = true
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [:id]

  if ENV["ACTION_CABLE_ALLOWED_ORIGINS"].present?
    config.action_cable.allowed_request_origins = ENV["ACTION_CABLE_ALLOWED_ORIGINS"].split(",")
  end

  config.action_mailer.default_url_options = { host: ENV.fetch("APP_HOST", "localhost"), protocol: "https" }
  config.action_mailer.raise_delivery_errors = true
  if ENV["SMTP_ADDRESS"].present?
    config.action_mailer.delivery_method = :smtp
    config.action_mailer.smtp_settings = {
      address: ENV["SMTP_ADDRESS"],
      port: ENV.fetch("SMTP_PORT", 587).to_i,
      domain: ENV["SMTP_DOMAIN"],
      user_name: ENV["SMTP_USERNAME"],
      password: ENV["SMTP_PASSWORD"],
      authentication: :plain,
      enable_starttls_auto: true
    }.compact
  end

  if ENV["EXCEPTION_RECIPIENTS"].present?
    config.middleware.use ExceptionNotification::Rack,
      email: {
        email_prefix: "[Apphera] ",
        sender_address: ENV.fetch("MAILER_SENDER", "noreply@#{ENV.fetch("APP_HOST", "localhost")}"),
        exception_recipients: ENV["EXCEPTION_RECIPIENTS"].split(",")
      }
  end
end
