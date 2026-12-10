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

  test "skips the reserved example domain to deduce the organization (#243)" do
    assert_equal "Étude Legall", Contact.organization_for("anne.legall@etude-legall.example.org")
    assert_equal "Lilas Immobilier", Contact.organization_for("julien@lilas-immobilier.example.com")
    assert_nil Contact.organization_for("patrick.guillou@example.org")
    assert_nil Contact.organization_for("maud@example.net")
  end

  test "shows its name, or its address without one" do
    assert_equal "Claire Dubois", @project.contacts.new(name: "Claire Dubois", address: "c@etude.fr").display_name
    assert_equal "c@etude.fr", @project.contacts.new(address: "c@etude.fr").display_name
    assert_equal "Contact sans nom", @project.contacts.new.display_name
  end

  test "guesses the website domain of an organization from an address" do
    assert_equal "banque-horizon.fr", Contact.website_domain_for("a@mail.banque-horizon.fr")
    assert_equal "etude.co.uk", Contact.website_domain_for("a@etude.co.uk")
    assert_nil Contact.website_domain_for("a@gmail.com")
    assert_nil Contact.website_domain_for("claire@etude-dubois.example")
    assert_nil Contact.website_domain_for("anne.legall@etude-legall.example.org")
    assert_nil Contact.website_domain_for(nil)
  end

  test "keeps the role short" do
    contact = @project.contacts.new(address: "c@etude.fr", role: "x" * 61)

    assert_not contact.valid?
    assert contact.errors.of_kind?(:role, :too_long)
  end

  test "lists the project mails of the contact, newest first, without removed mails or other projects" do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    contact = @project.contacts.create!(address: "claire@etude.fr")
    older = attach(user, "<1@x>", from: "claire@etude.fr", sent_at: 3.days.ago)
    newer = attach(user, "<2@x>", from: "lea@example.com", cc: ["claire@etude.fr"], sent_at: 1.day.ago)
    removed = attach(user, "<3@x>", from: "claire@etude.fr", sent_at: 2.days.ago)
    @project.project_emails.find_by!(email: removed).update!(removed_at: Time.current)
    user.emails.create!(message_id: "<4@x>", from_address: "claire@etude.fr")

    assert_equal [newer, older], contact.emails.to_a
    assert_empty @project.contacts.create!(name: "Sans adresse").emails
  end

  test "lists the pieces received in mails sent by the contact" do
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    contact = @project.contacts.create!(address: "claire@etude.fr")
    from_contact = attach(user, "<1@x>", from: "claire@etude.fr")
    to_contact = attach(user, "<2@x>", from: "lea@example.com", to: ["claire@etude.fr"])
    acte = @project.documents.create!(name: "Projet d'acte.pdf", email: from_contact, received_at: 2.days.ago)
    acte_v2 = @project.documents.create!(name: "Projet d'acte v2.pdf", email: from_contact, original: acte, received_at: 1.day.ago)
    @project.documents.create!(name: "RIB.pdf", email: to_contact)

    assert_equal [acte_v2, acte], contact.sent_documents.to_a
    assert_equal [[acte.id, acte_v2, 2]], contact.sent_pieces.map { |piece| [piece.piece_id, piece.document, piece.version_count] }
  end

  private

  def attach(user, message_id, from:, to: [], cc: [], sent_at: nil)
    user.emails.create!(message_id:, from_address: from, to_addresses: to, cc_addresses: cc, sent_at:).tap do |email|
      ProjectEmail.create!(project: @project, email:)
    end
  end
end
