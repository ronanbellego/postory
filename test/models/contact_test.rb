require "test_helper"

class ContactTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement", inbound_token: "token-1")
  end

  test "normalizes the address" do
    contact = @project.contacts.create!(address: " Notaire@Etude.FR ")

    assert_equal "notaire@etude.fr", contact.address
  end

  test "keeps one contact per address in a project" do
    @project.contacts.create!(address: "notaire@etude.fr")

    assert_raises(ActiveRecord::RecordNotUnique) { @project.contacts.create!(address: " NOTAIRE@etude.fr") }
  end
end
