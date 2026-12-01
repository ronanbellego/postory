ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Mot de passe conforme à la politique de User : 12 caractères minimum,
    # au moins une majuscule, un chiffre et un caractère spécial.
    VALID_PASSWORD = "Postory-Test-2026!".freeze

    # Add more helper methods to be used by all tests here...
  end
end

module ActionDispatch
  class IntegrationTest
    # Donne accès à sign_in(user) dans les tests de contrôleur.
    include Devise::Test::IntegrationHelpers
  end
end
