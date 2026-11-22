require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_view/railtie"
require "action_cable/engine"
require "sprockets/railtie"

Bundler.require(*Rails.groups)

module Apphera
  class Application < Rails::Application
    config.load_defaults 8.0

    config.autoload_lib(ignore: %w[assets tasks])

    # Background jobs run on Sidekiq (app/workers use Sidekiq::Job directly;
    # ActiveJob is routed there too).
    config.active_job.queue_adapter = :sidekiq

    # The legacy schema has many nullable foreign keys (and a few associations
    # to models that no longer exist), so keep belongs_to optional as before.
    config.active_record.belongs_to_required_by_default = false

    # db/structure.sql preserves the PostGIS / full-text indexes exactly.
    config.active_record.schema_format = :ruby

    config.time_zone = ENV.fetch("TIME_ZONE", "UTC")
  end
end
