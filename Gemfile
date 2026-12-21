source "https://rubygems.org"

# Rails
gem "rails", "~> 8.1.4", ">= 8.1.4.1"

# Database
gem "pg", "~> 1.1"

# Web server
gem "puma", ">= 5.0"

# JavaScript
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[windows jruby]

# Database-backed adapters
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Performance
gem "bootsnap", require: false

# Deployment
gem "kamal", require: false
gem "thruster", require: false

# Active Storage : pas de gem image_processing. Postory ne crée aucune variante d'image, et la version 1.x
# portait deux failles critiques (GHSA-jm85-wxjw-3vv5, GHSA-v99p-m5vm-fqqc). La réinstaller en 2.x si besoin.

# Frontend
gem "sprockets-rails"
gem "bootstrap", "~> 5.3"
gem "autoprefixer-rails"
gem "font-awesome-sass", "~> 6.1"
gem "simple_form", github: "heartcombo/simple_form"
gem "sassc-rails"
gem "cloudinary"

# Authentication
gem "devise"
gem "devise-i18n", "~> 1.16"

# Import Gmail (#7) : autorisation OAuth de Google (scope gmail.readonly) et appels à l'API Gmail
gem "omniauth-google-oauth2", "~> 1.2"
gem "omniauth-rails_csrf_protection", "~> 2.0"
gem "google-apis-gmail_v1", "~> 0.56"

# French translations
gem "rails-i18n", "~> 8.1.1"

# Extraction du texte des pièces PDF et DOCX (#173) ; rubyzip ici, et pas seulement via selenium-webdriver
# (groupe test), pour être installé en production
gem "pdf-reader", "~> 2.16"
gem "rubyzip", "~> 3.0"

group :development, :test do
  gem "dotenv-rails"
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
  gem "letter_opener"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end
