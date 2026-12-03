require_relative "boot"

require "rails/all"

# Require the gems listed in the Gemfile, including any gems you've
# limited to :development, :test, or :production.
Bundler.require(*Rails.groups)

module Postory
  class Application < Rails::Application
    config.generators do |generate|
      generate.assets false
      generate.helper false
      generate.test_framework :test_unit, fixture: false
    end

    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Nom de l'application affiché dans l'interface et les mails (le projet s'appelait Postory)
    config.x.app_name = "Emailia.me"

    # Application locale.
    config.i18n.default_locale = :fr
    config.i18n.available_locales = %i[fr en]
    config.i18n.fallbacks = [:en]

    # Application time zone.
    config.time_zone = "Paris"

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain .rb files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
