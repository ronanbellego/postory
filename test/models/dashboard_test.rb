require "test_helper"

class DashboardTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @today = Date.new(2026, 12, 7)
    @project = reading_project
  end

  test "lists every attached mail with a suggestion to examine, newest first and undated last (#175)" do
    old = thread_mail(@project, "<old@n.fr>", sent_at: 3.months.ago)
    recent = thread_mail(@project, "<recent@n.fr>", sent_at: 1.hour.ago)
    undated = thread_mail(@project, "<undated@n.fr>", sent_at: nil)
    thread_mail(@project, "<quiet@n.fr>", sent_at: 2.hours.ago)
    removed = thread_mail(@project, "<removed@n.fr>", sent_at: 1.minute.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)
    [old, recent, undated, removed].each { |email| suggestion_for(@project, email) }

    dashboard = Dashboard.new(@project, today: @today)

    assert dashboard.emails?
    assert_equal [recent, old, undated], dashboard.emails_to_process
    assert_equal "unread", dashboard.reading_state(recent)
  end

  test "drops a mail once all its suggestions are accepted or refused, and leaves out the amounts (#175)" do
    processed = thread_mail(@project, "<processed@n.fr>", sent_at: 1.day.ago)
    suggestion_for(@project, processed, title: "Signer", status: "accepted")
    suggestion_for(@project, processed, title: "Payer", status: "rejected")
    amounts = thread_mail(@project, "<amounts@n.fr>", sent_at: 2.days.ago)
    suggestion_for(@project, amounts, kind: "amount", title: "Prix", payload: { "amount" => 250_000 })

    assert_empty Dashboard.new(@project, today: @today).emails_to_process
  end

  test "has no mail for a new project" do
    dashboard = Dashboard.new(@project, today: @today)

    assert_not dashboard.emails?
    assert_empty dashboard.emails_to_process
  end

  test "counts the suggestions to examine of the mails still attached, without the amounts" do
    offre = thread_mail(@project, "<offre@n.fr>", sent_at: 2.days.ago)
    removed = thread_mail(@project, "<removed@n.fr>", sent_at: 1.day.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)
    suggestion_for(@project, offre, title: "Signer")
    suggestion_for(@project, offre, kind: "document", title: "Offre", payload: { "filename" => "offre.pdf" })
    suggestion_for(@project, offre, title: "Payer", status: "rejected")
    suggestion_for(@project, offre, kind: "amount", title: "Prix", payload: { "amount" => 250_000 })
    suggestion_for(@project, removed)

    assert_equal 2, Dashboard.new(@project, today: @today).pending_suggestions_count
  end

  test "groups the suggestions to examine of a mail by view, Timeline first, without the amounts" do
    offre = thread_mail(@project, "<offre@n.fr>", sent_at: 2.days.ago)
    suggestion_for(@project, offre, kind: "amount", title: "Prix")
    document = suggestion_for(@project, offre, kind: "document", title: "Offre")
    task = suggestion_for(@project, offre, title: "Signer")
    suggestion_for(@project, offre, title: "Refusée", status: "rejected")

    suggestions = Dashboard.new(@project, today: @today).suggestions(offre)

    assert_equal %w[timeline library], suggestions.keys
    assert_equal [[task], [document]], suggestions.values
  end

  test "shows the pieces that a mail to process brought to the Library" do
    email = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago)
    suggestion_for(@project, email)
    piece = @project.documents.create!(name: "Compromis.pdf", email:)

    assert_equal [piece], Dashboard.new(@project, today: @today).pieces(email)
  end
end
