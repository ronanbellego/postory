require "test_helper"

class DashboardTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @today = Date.new(2026, 12, 7)
    @project = reading_project
  end

  test "lists every attached mail with a suggestion to examine, newest first and undated last (#175)" do
    old = mail("<old@n.fr>", sent_at: 3.months.ago)
    recent = mail("<recent@n.fr>", sent_at: 1.hour.ago)
    undated = mail("<undated@n.fr>", sent_at: nil)
    mail("<quiet@n.fr>", sent_at: 2.hours.ago)
    removed = mail("<removed@n.fr>", sent_at: 1.minute.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)
    [old, recent, undated, removed].each { |email| suggestion_for(@project, email) }

    dashboard = Dashboard.new(@project, today: @today)

    assert dashboard.emails?
    assert_equal [recent, old, undated], dashboard.emails_to_process
    assert_equal "unread", dashboard.reading_state(recent)
  end

  test "drops a mail once all its suggestions are accepted or refused, and leaves out the amounts (#175)" do
    processed = mail("<processed@n.fr>", sent_at: 1.day.ago)
    suggestion_for(@project, processed, title: "Signer", status: "accepted")
    suggestion_for(@project, processed, title: "Payer", status: "rejected")
    amounts = mail("<amounts@n.fr>", sent_at: 2.days.ago)
    suggestion_for(@project, amounts, kind: "amount", title: "Prix", payload: { "amount" => 250_000 })

    assert_empty Dashboard.new(@project, today: @today).emails_to_process
  end

  test "has no mail for a new project" do
    dashboard = Dashboard.new(@project, today: @today)

    assert_not dashboard.emails?
    assert_empty dashboard.emails_to_process
  end

  test "counts what waits for a decision in the mails still attached, without the amounts" do
    offre = mail("<offre@n.fr>", sent_at: 2.days.ago)
    removed = mail("<removed@n.fr>", sent_at: 1.day.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)
    suggestion_for(@project, offre, title: "Signer")
    suggestion_for(@project, offre, kind: "document", title: "Offre", payload: { "filename" => "offre.pdf" })
    suggestion_for(@project, offre, title: "Payer", status: "rejected")
    suggestion_for(@project, offre, kind: "amount", title: "Prix", payload: { "amount" => 250_000 })
    suggestion_for(@project, removed)
    @project.documents.create!(name: "Offre.pdf", email: offre, status: "pending")
    @project.documents.create!(name: "Retiré.pdf", email: removed, status: "pending")

    dashboard = Dashboard.new(@project, today: @today)

    assert_equal 3, dashboard.pending_total
    assert_equal 3, dashboard.pending_count(offre)
  end

  test "groups the suggestions to examine of a mail by view, Timeline first, without the amounts" do
    offre = mail("<offre@n.fr>", sent_at: 2.days.ago)
    suggestion_for(@project, offre, kind: "amount", title: "Prix")
    document = suggestion_for(@project, offre, kind: "document", title: "Offre")
    task = suggestion_for(@project, offre, title: "Signer")
    suggestion_for(@project, offre, title: "Refusée", status: "rejected")

    suggestions = Dashboard.new(@project, today: @today).suggestions(offre)

    assert_equal %w[timeline library], suggestions.keys
    assert_equal [[task], [document]], suggestions.values
  end

  test "keeps a mail to process while one of its pieces waits for validation, then shows it as added (#172)" do
    email = mail("<2@n.fr>", sent_at: 1.day.ago)
    piece = @project.documents.create!(name: "Compromis.pdf", email:, status: "pending")
    @project.documents.create!(name: "Refusée.pdf", email:, status: "rejected")

    dashboard = Dashboard.new(@project, today: @today)
    assert_equal [email], dashboard.emails_to_process
    assert_equal [piece], dashboard.pieces(email)

    suggestion_for(@project, email)
    piece.update!(status: "accepted")
    assert_equal [piece], Dashboard.new(@project, today: @today).pieces(email)
  end

  test "lets a pending suggestion that cites a piece stand for it, so it is not proposed twice (#172)" do
    email = mail("<2@n.fr>", sent_at: 1.day.ago)
    piece = @project.documents.create!(name: "DPE.pdf", email:, status: "pending")
    suggestion_for(@project, email, kind: "document", title: "DPE").update!(document: piece)

    dashboard = Dashboard.new(@project, today: @today)

    assert_empty dashboard.pieces(email)
    assert_equal 1, dashboard.pending_count(email)
  end

  test "shows a pending contact under the mail where it appeared in the project (#172)" do
    first = thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    second = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago)
    claire = @project.contacts.find_by!(address: "claire@notaire.fr")

    dashboard = Dashboard.new(@project, today: @today)

    assert claire.pending?
    assert_equal [first], dashboard.emails_to_process
    assert_equal [claire], dashboard.new_contacts(first)
    assert_empty dashboard.new_contacts(second)

    claire.review!("rejected")
    assert_empty Dashboard.new(@project, today: @today).emails_to_process
  end

  private

  # Un mail rattaché dont le contact est déjà accepté : seuls les tests des contacts gardent un contact en attente
  def mail(message_id, sent_at:)
    email = thread_mail(@project, message_id, sent_at:)
    @project.contacts.pending.update_all(status: "accepted")
    email
  end
end
