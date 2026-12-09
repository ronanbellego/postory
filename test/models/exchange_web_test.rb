require "test_helper"

class ExchangeWebTest < ActiveSupport::TestCase
  # Les mails passent par ProjectEmail, comme dans l'application : ContactExtractor crée les contacts
  # et écarte les membres du projet, qui restent des participants de la toile.
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", first_name: "Léa")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
  end

  test "links a member and a contact through a real attached mail, though the member is no contact" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])

    web = ExchangeWeb.new(@project)

    assert_not @project.contacts.exists?(address: "lea@example.com")
    assert_equal({ ["Léa", "claire@etude.fr"] => 1 }, pairs(web))
    lea = web.nodes.find { |node| node.participant.member? }
    assert_equal @user, lea.participant.user
    assert_nil lea.participant.contact
  end

  test "links the sender to each recipient, copies included, and counts the mails of each pair" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])
    attach("<2@x>", from: "lea@example.com", to: ["claire@etude.fr"], cc: ["marc@banque.fr"])

    assert_equal({ ["Léa", "claire@etude.fr"] => 2, ["Léa", "marc@banque.fr"] => 1 }, pairs(ExchangeWeb.new(@project)))
  end

  test "does not link two recipients of the same mail, nor count mails removed from the project" do
    attach("<1@x>", from: "lea@example.com", to: ["claire@etude.fr", "marc@banque.fr"])
    removed = attach("<2@x>", from: "claire@etude.fr", to: ["marc@banque.fr"])
    @project.project_emails.find_by!(email: removed).update!(removed_at: Time.current)

    assert_equal({ ["Léa", "claire@etude.fr"] => 1, ["Léa", "marc@banque.fr"] => 1 }, pairs(ExchangeWeb.new(@project)))
  end

  test "uses the mails given by the directory instead of loading them again" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])
    emails = Directory.new(@project).project_emails

    assert_equal 1, ExchangeWeb.new(@project, emails: emails).links.size
    assert ExchangeWeb.new(@project, emails: []).empty?
  end

  test "puts the most active participant at the center and the others around it" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])
    attach("<2@x>", from: "lea@example.com", to: ["marc@banque.fr"])

    nodes = ExchangeWeb.new(@project).nodes

    assert_equal @user, nodes.first.participant.user
    assert nodes.first.center?
    assert_equal [2, 1, 1], nodes.map(&:mail_count)
    assert(nodes.drop(1).none?(&:center?))
    assert(nodes.all? { |node| node.x.between?(10, 90) && node.y.between?(10, 90) })
  end

  test "prefers a member at the center when a contact is as active" do
    attach("<1@x>", from: "lea@example.com", to: ["anne@agence.fr"])

    assert_equal @user, ExchangeWeb.new(@project).nodes.first.participant.user
  end

  test "scales the stroke with the number of mails" do
    3.times { |i| attach("<c#{i}@x>", from: "claire@etude.fr", to: ["lea@example.com"]) }
    attach("<m@x>", from: "marc@banque.fr", to: ["lea@example.com"])

    web = ExchangeWeb.new(@project)

    assert_equal [7.0, 1.2], web.links.map { |link| web.stroke_width(link) }
  end

  test "keeps only the most active participants" do
    (ExchangeWeb::MAX_NODES + 2).times { |i| attach("<p#{i}@x>", from: "lea@example.com", to: ["personne#{i}@example.com"]) }

    web = ExchangeWeb.new(@project)

    assert_equal ExchangeWeb::MAX_NODES, web.nodes.size
    assert_equal ExchangeWeb::MAX_NODES + 3, web.active_participant_count # Léa et les 14 personnes
    assert web.truncated?
  end

  test "is empty without any exchange" do
    attach("<1@x>", from: "claire@etude.fr")

    assert ExchangeWeb.new(@project).empty?
  end

  private

  def attach(message_id, from:, to: [], cc: [])
    @user.emails.create!(message_id:, from_address: from, to_addresses: to, cc_addresses: cc).tap do |email|
      ProjectEmail.create!(project: @project, email:)
      @project.contacts.pending.update_all(status: "accepted") # la toile ne montre que l'Annuaire (#172)
    end
  end

  def pairs(web)
    web.links.to_h { |link| [[link.source, link.target].map { |node| node.participant.name }.sort, link.mail_count] }
  end
end
