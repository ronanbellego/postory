require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile.
Bundler.require(*Rails.groups)

module Postory
  class Application < Rails::Application
    config.generators do |generate|
      generate.assets false
      generate.helper false
      generate.test_framework :test_unit, fixture: false
    end

    # Initialize configuration defaults for Rails.
    config.load_defaults 8.1

    # Application locale.
    config.i18n.default_locale = :fr
    config.i18n.available_locales = %i[fr en]
    config.i18n.fallbacks = [:en]

    # Autoload configuration.
    config.autoload_lib(ignore: %w[assets tasks])
  end
end
