require "test_helper"

class DirectoryTest < ActiveSupport::TestCase
  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @lea, role: "owner")
  end

  test "counts the mails of each contact, copies included, and dates the last exchange" do
    add_mail("Projet de compromis", from: "claire@etude-dubois.fr", cc: ["julien@agence-lilas.fr"], sent_at: "2026-10-14 10:30")
    add_mail("Re: Projet de compromis", from: "claire@etude-dubois.fr", sent_at: "2026-10-17 16:05")
    add_mail("Offre acceptée", from: "julien@agence-lilas.fr", sent_at: "2026-10-02 18:12")

    rows = Directory.new(@project).rows.to_h { |row| [row.contact.address, row] }

    assert_equal 2, rows["claire@etude-dubois.fr"].mail_count
    assert_equal Time.zone.parse("2026-10-17 16:05"), rows["claire@etude-dubois.fr"].last_exchange_at
    assert_equal 2, rows["julien@agence-lilas.fr"].mail_count
  end

  test "leaves out mails removed from the project and mails of other projects" do
    add_mail("Gardé", from: "claire@etude-dubois.fr", sent_at: "2026-10-14 10:30")
    add_mail("Retiré", from: "claire@etude-dubois.fr", sent_at: "2026-10-15 10:30", removed: true)
    other = Project.create!(title: "Autre")
    ProjectEmail.create!(project: other, email: @lea.emails.create!(message_id: "<x@example.com>", from_address: "claire@etude-dubois.fr",
                                                                   subject: "Autre", sent_at: Time.current))

    assert_equal 1, Directory.new(@project).rows.sole.mail_count
  end

  test "lists only the accepted contacts (#172)" do
    add_mail("Projet de compromis", from: "claire@etude-dubois.fr", sent_at: "2026-10-14 10:30")
    @project.contacts.create!(name: "En attente", address: "attente@n.fr", status: "pending")
    @project.contacts.create!(name: "Refusé", address: "refuse@n.fr", status: "rejected")

    assert_equal ["claire@etude-dubois.fr"], Directory.new(@project).rows.map { |row| row.contact.address }
  end

  test "lists the most recent exchanges first, contacts without mail last" do
    @project.contacts.create!(name: "Gardien")
    add_mail("Ancien", from: "marc@diag-habitat.fr", sent_at: "2026-10-09 11:45")
    add_mail("Récent", from: "sophie@banque-horizon.fr", sent_at: "2026-11-24 09:20")

    assert_equal %w[sophie@banque-horizon.fr marc@diag-habitat.fr Gardien],
                 Directory.new(@project).rows.map { |row| row.contact.display_name }
  end

  test "groups contacts by organization, counting mails, threads and pieces once" do
    first = add_mail("Compromis", from: "claire@etude-dubois.fr", cc: ["clerc@etude-dubois.fr"], sent_at: "2026-10-14 10:30")
    reply = add_mail("TR: Compromis", from: "clerc@etude-dubois.fr", sent_at: "2026-10-15 10:30", in_reply_to: first)
    add_mail("Pièces d'identité", from: "clerc@mail.etude-dubois.fr", sent_at: "2026-10-16 10:30")
    add_mail("Assurance", from: "voisin@gmail.com", sent_at: "2026-10-16 10:30")
    compromis = @project.documents.create!(name: "compromis.pdf", email: first)
    @project.documents.create!(name: "compromis-v2.pdf", email: reply, original: compromis)
    @project.documents.create!(name: "dpe.pdf", email: reply)

    organizations = Directory.new(@project).organizations

    assert_equal ["Étude Dubois", nil], organizations.map(&:name)
    notary = organizations.first
    assert_equal({ people: 3, mails: 3, threads: 2, pieces: 2 },
                 { people: notary.people_count, mails: notary.mail_count, threads: notary.thread_count, pieces: notary.piece_count })
    assert_equal "https://etude-dubois.fr", notary.website
    assert_equal ["voisin@gmail.com"], organizations.last.rows.map { |row| row.contact.address }
    assert_nil organizations.last.website
  end

  test "knows when each contact appeared in the project: its first mail" do
    add_mail("Relance", from: "claire@etude-dubois.fr", sent_at: "2026-10-20 09:00")
    first = add_mail("Projet de compromis", from: "claire@etude-dubois.fr", sent_at: "2026-10-14 10:30")
    @project.contacts.create!(name: "Gardien")

    rows = Directory.new(@project).rows.to_h { |row| [row.contact.display_name, row] }

    assert_equal first, rows["claire@etude-dubois.fr"].first_email
    assert_nil rows["Gardien"].first_email
  end

  test "is empty without contacts" do
    assert Directory.new(@project).empty?
  end

  private

  def add_mail(subject, from:, sent_at:, cc: [], removed: false, in_reply_to: nil)
    email = @lea.emails.create!(message_id: "<#{SecureRandom.hex(4)}@example.com>", from_address: from,
                                to_addresses: ["lea@example.com"], cc_addresses: cc, subject: subject,
                                sent_at: Time.zone.parse(sent_at),
                                in_reply_to: in_reply_to&.message_id)
    ProjectEmail.create!(project: @project, email: email, removed_at: (Time.current if removed))
    @project.contacts.pending.update_all(status: "accepted") # sans validation, pas d'Annuaire (#172)
    email
  end
end
