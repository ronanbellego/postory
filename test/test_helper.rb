ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end

# Remplace la lecture des libellés Gmail le temps d'un bloc : les tests n'appellent jamais Google.
# GmailLabelLister.new renvoie un faux dont « call » rend les libellés donnés, ou lève l'erreur donnée.
module GmailTestHelper
  def with_gmail_labels(labels = [], error: nil)
    lister = Object.new
    lister.define_singleton_method(:call) { error ? raise(error) : labels }
    GmailLabelLister.singleton_class.define_method(:new) { |*| lister }
    yield
  ensure
    GmailLabelLister.singleton_class.remove_method(:new)
  end

  def gmail_label(id, name, threads_total = 0)
    GmailLabelLister::Label.new(id:, name:, threads_total:)
  end
end

module ActionDispatch
  class IntegrationTest
    # Donne accès à sign_in(user) dans les tests de contrôleur.
    include Devise::Test::IntegrationHelpers
  end
end
