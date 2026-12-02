require "test_helper"

class ExchangeWebTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @lea = @project.contacts.create!(name: "Léa Martin", address: "lea@example.com")
    @claire = @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.fr", organization: "Étude")
    @marc = @project.contacts.create!(name: "Marc Lefèvre", address: "marc@banque.fr", organization: "Banque")
  end

  test "links the sender to each recipient, copies included, and counts the mails of each pair" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])
    attach("<2@x>", from: "lea@example.com", to: ["claire@etude.fr"], cc: ["marc@banque.fr"])

    web = ExchangeWeb.new(@project)

    assert_equal({ %w[Claire\ Dubois Léa\ Martin] => 2, %w[Léa\ Martin Marc\ Lefèvre] => 1 }, pairs(web))
  end

  test "does not link two recipients of the same mail, nor count ignored mails" do
    attach("<1@x>", from: "lea@example.com", to: ["claire@etude.fr", "marc@banque.fr"])
    attach("<2@x>", from: "claire@etude.fr", to: ["marc@banque.fr"]).update!(ignored_at: Time.current)

    web = ExchangeWeb.new(@project)

    assert_equal({ %w[Claire\ Dubois Léa\ Martin] => 1, %w[Léa\ Martin Marc\ Lefèvre] => 1 }, pairs(web))
  end

  test "puts the most active contact at the center and the others around it" do
    attach("<1@x>", from: "claire@etude.fr", to: ["lea@example.com"])
    attach("<2@x>", from: "lea@example.com", to: ["marc@banque.fr"])

    nodes = ExchangeWeb.new(@project).nodes

    assert_equal @lea, nodes.first.contact
    assert nodes.first.center?
    assert_equal [2, 1, 1], nodes.map(&:mail_count)
    assert(nodes.drop(1).none?(&:center?))
    assert(nodes.all? { |node| node.x.between?(10, 90) && node.y.between?(10, 90) })
  end

  test "scales the stroke with the number of mails" do
    3.times { |i| attach("<c#{i}@x>", from: "claire@etude.fr", to: ["lea@example.com"]) }
    attach("<m@x>", from: "marc@banque.fr", to: ["lea@example.com"])

    web = ExchangeWeb.new(@project)

    assert_equal [7.0, 1.2], web.links.map { |link| web.stroke_width(link) }
  end

  test "keeps only the most active contacts" do
    (ExchangeWeb::MAX_NODES + 2).times do |i|
      @project.contacts.create!(address: "personne#{i}@example.com")
      attach("<p#{i}@x>", from: "lea@example.com", to: ["personne#{i}@example.com"])
    end

    web = ExchangeWeb.new(@project)

    assert_equal ExchangeWeb::MAX_NODES, web.nodes.size
    assert_equal ExchangeWeb::MAX_NODES + 3, web.active_contact_count # Léa et les 14 personnes
    assert web.truncated?
  end

  test "is empty without any exchange between contacts" do
    attach("<1@x>", from: "claire@etude.fr")
    attach("<2@x>", from: "lea@example.com", to: ["claire@etude.fr"]).update!(ignored_at: Time.current)

    assert ExchangeWeb.new(@project).empty?
  end

  private

  def attach(message_id, from:, to: [], cc: [])
    @user.emails.create!(message_id:, from_address: from, to_addresses: to, cc_addresses: cc).tap do |email|
      ProjectEmail.create!(project: @project, email:)
    end
  end

  def pairs(web)
    web.links.to_h { |link| [[link.source, link.target].map { |node| node.contact.display_name }.sort, link.mail_count] }
  end
end
