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

  test "deduces the organization from the domain of the address" do
    assert_equal "Étude Martin", Contact.organization_for("notaire@etude-martin.fr")
    assert_equal "Étude Martin et Associés", Contact.organization_for("a@mail.etude-martin-et-associes.fr")
    assert_equal "Banque Horizon", Contact.organization_for("a@banque-horizon.co.uk")
  end

  test "deduces no organization from a personal mailbox or a missing address" do
    assert_nil Contact.organization_for("julien.morel@gmail.com")
    assert_nil Contact.organization_for("lea@orange.fr")
    assert_nil Contact.organization_for(nil)
  end

  test "shows its name, or its address without one" do
    assert_equal "Claire Dubois", @project.contacts.new(name: "Claire Dubois", address: "c@etude.fr").display_name
    assert_equal "c@etude.fr", @project.contacts.new(address: "c@etude.fr").display_name
  end

  test "guesses the website domain of an organization from an address" do
    assert_equal "banque-horizon.fr", Contact.website_domain_for("a@mail.banque-horizon.fr")
    assert_equal "etude.co.uk", Contact.website_domain_for("a@etude.co.uk")
    assert_nil Contact.website_domain_for("a@gmail.com")
    assert_nil Contact.website_domain_for("claire@etude-dubois.example")
    assert_nil Contact.website_domain_for(nil)
  end

  test "keeps the role short" do
    contact = @project.contacts.new(address: "c@etude.fr", role: "x" * 61)

    assert_not contact.valid?
    assert contact.errors.of_kind?(:role, :too_long)
  end
end
