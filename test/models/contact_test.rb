require "test_helper"

class ContactTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
  end

  test "normalizes the address" do
    contact = @project.contacts.create!(address: " Notaire@Etude.FR ")

    assert_equal "notaire@etude.fr", contact.address
  end

  test "keeps one contact per address in a project" do
    @project.contacts.create!(address: "notaire@etude.fr")

    assert_not @project.contacts.new(address: " NOTAIRE@etude.fr").valid?
  end

  test "allows the same address in another project" do
    @project.contacts.create!(address: "notaire@etude.fr")
    other = Project.create!(title: "Succession")

    assert other.contacts.new(address: "notaire@etude.fr").valid?
  end

  test "allows several contacts without address" do
    @project.contacts.create!(name: "Gardien")

    assert @project.contacts.new(name: "Voisin").valid?
  end
end
