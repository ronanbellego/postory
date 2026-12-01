require "active_support/core_ext/integer/time"

# rubocop:disable-next Metrics/BlockLength
Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Make code changes take effect immediately without server restart.
  config.enable_reloading = true

  # Do not eager load code on boot.
  config.eager_load = false

  # Show full error reports.
  config.consider_all_requests_local = true

  # Enable server timing.
  config.server_timing = true

  # Enable/disable Action Controller caching.
  if Rails.root.join("tmp/caching-dev.txt").exist?
    config.action_controller.perform_caching = true
    config.action_controller.enable_fragment_cache_logging = true
    config.public_file_server.headers = { "cache-control" => "public, max-age=#{2.days.to_i}" }
  else
    config.action_controller.perform_caching = false
  end

  # Change to :null_store to avoid caching.
  config.cache_store = :memory_store

  # Store uploaded files on the local file system.
  config.active_storage.service = :local

  # Email configuration: preview emails in the browser.
  config.action_mailer.delivery_method = :letter_opener
  config.action_mailer.perform_deliveries = true
  config.action_mailer.raise_delivery_errors = true
  config.action_mailer.perform_caching = false
  config.action_mailer.default_url_options = {
    host: "localhost",
    port: 3000,
    protocol: "http"
  }

  # Print deprecation notices to the Rails logger.
  config.active_support.deprecation = :log

  # Raise error on page load if there are pending migrations.
  config.active_record.migration_error = :page_load

  # Highlight code that triggered database queries in logs.
  config.active_record.verbose_query_logs = true

  # Append comments with runtime information tags to SQL queries.
  config.active_record.query_log_tags_enabled = true

  # Highlight code that triggered background jobs.
  config.active_job.verbose_enqueue_logs = true

  # Highlight code that triggered redirects.
  config.action_dispatch.verbose_redirect_logs = true

  # Suppress logger output for asset requests.
  config.assets.quiet = true

  # Raises error for missing translations.
  # config.i18n.raise_on_missing_translations = true

  # Annotate rendered templates with file names.
  config.action_view.annotate_rendered_view_with_filenames = true

  # Uncomment to allow Action Cable access from any origin.
  # config.action_cable.disable_request_forgery_protection = true

  # Raise error for missing before_action callbacks.
  config.action_controller.raise_on_missing_callback_actions = true

  # Apply RuboCop autocorrection to generated files.
  # config.generators.apply_rubocop_autocorrect_after_generate!
end
