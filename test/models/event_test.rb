require "test_helper"

class EventTest < ActiveSupport::TestCase
  test "does not require a contact or an email" do
    project = Project.create!(title: "Achat appartement", inbound_token: "token-1")
    event = project.events.create!(kind: "todo", title: "Envoyer le RIB", ends_on: Date.new(2026, 12, 10), status: "open")

    assert event.persisted?
    assert_nil event.contact
    assert_nil event.email
  end
end
