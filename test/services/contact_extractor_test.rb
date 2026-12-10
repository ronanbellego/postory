require "test_helper"

class ContactExtractorTest < ActiveSupport::TestCase
  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @lea, role: "owner")
  end

  test "creates a contact for the sender, the recipients and the copies, members aside" do
    email = build_email(from: "Claire.Dubois@Etude-Dubois.fr", from_name: "Claire Dubois",
                        to: ["lea@example.com", "banque@credit-agricole.fr"], cc: ["julien@gmail.com"])

    contacts = ContactExtractor.new(@project, email).call

    assert_equal %w[claire.dubois@etude-dubois.fr banque@credit-agricole.fr julien@gmail.com], contacts.map(&:address)
    assert_equal ["Claire Dubois", nil, nil], contacts.map(&:name)
    assert_equal ["Étude Dubois", "Crédit Agricole", nil], contacts.map(&:organization)
    assert contacts.all?(&:new?), "an extracted contact has not been reviewed yet"
    assert_not @project.contacts.exists?(address: "lea@example.com")
  end

  test "keeps an existing contact as the user left it, only adding a missing name" do
    reviewed = @project.contacts.create!(address: "claire@etude.fr", organization: "Maître Dubois", role: "Notaire",
                                         reviewed_at: Time.current)
    email = build_email(from: "claire@etude.fr", from_name: "Claire Dubois")

    assert_no_difference -> { @project.contacts.count } do
      ContactExtractor.new(@project, email).call
    end

    reviewed.reload
    assert_equal ["Claire Dubois", "Maître Dubois", "Notaire"], [reviewed.name, reviewed.organization, reviewed.role]
    assert_not reviewed.new?
  end

  test "runs when a mail is attached to a project" do
    email = build_email(from: "agence@lilas.fr", to: ["lea@example.com"])

    assert_difference -> { @project.contacts.count }, 1 do
      ProjectEmail.create!(project: @project, email: email)
    end
  end

  test "adds the new contacts to the Annuaire without validation, and never brings back a refused one (#253)" do
    refused = @project.contacts.create!(address: "julien@gmail.com", status: "rejected")
    email = build_email(from: "claire@etude-dubois.fr", to: ["julien@gmail.com"])

    ContactExtractor.new(@project, email).call

    assert_equal "accepted", @project.contacts.find_by!(address: "claire@etude-dubois.fr").status
    assert_equal "rejected", refused.reload.status
  end

  private

  def build_email(from:, from_name: nil, to: [], cc: [])
    @lea.emails.create!(message_id: "<#{SecureRandom.hex(4)}@example.com>", from_address: from, from_name: from_name,
                        to_addresses: to, cc_addresses: cc, subject: "Dossier", sent_at: Time.current)
  end
end
