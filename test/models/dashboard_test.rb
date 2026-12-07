require "test_helper"

class DashboardTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @today = Date.new(2026, 12, 7)
    @project = reading_project
  end

  test "lists the latest attached mails, newest first and undated last, without the removed ones" do
    old = thread_mail(@project, "<old@n.fr>", sent_at: 3.days.ago)
    recent = thread_mail(@project, "<recent@n.fr>", sent_at: 1.hour.ago)
    undated = thread_mail(@project, "<undated@n.fr>", sent_at: nil)
    removed = thread_mail(@project, "<removed@n.fr>", sent_at: 1.minute.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)

    dashboard = Dashboard.new(@project, today: @today)

    assert dashboard.emails?
    assert_equal [recent, old, undated], dashboard.recent_emails
    assert_equal "unread", dashboard.reading_state(recent)
  end

  test "keeps the latest mails only" do
    (Dashboard::RECENT_EMAILS_LIMIT + 2).times { |i| thread_mail(@project, "<#{i}@n.fr>", sent_at: i.hours.ago) }

    assert_equal Dashboard::RECENT_EMAILS_LIMIT, Dashboard.new(@project, today: @today).recent_emails.size
  end

  test "has no mail for a new project" do
    assert_not Dashboard.new(@project, today: @today).emails?
  end

  test "watches the nearest deadline from today and the late tasks" do
    task("Envoyer le RIB", ends_on: @today + 5)
    nearest = task("Attente : Offre de prêt", starts_on: @today - 10, ends_on: @today + 2)
    task("Signer", ends_on: @today + 1, status: "done")
    late = task("Appeler la banque", ends_on: @today - 1)
    older = task("Relancer le notaire", ends_on: @today - 4)
    @project.events.create!(kind: "event", title: "Signature", starts_on: @today + 1)

    dashboard = Dashboard.new(@project, today: @today)

    assert_equal nearest, dashboard.next_deadline
    assert_equal [older, late], dashboard.late_tasks
  end

  test "takes a task due today as the next deadline, not as late" do
    today_task = task("Envoyer le RIB", ends_on: @today)

    dashboard = Dashboard.new(@project, today: @today)
    assert_equal today_task, dashboard.next_deadline
    assert_empty dashboard.late_tasks
  end

  test "counts the pending suggestions of the mails still attached" do
    offre = thread_mail(@project, "<offre@n.fr>", sent_at: 2.days.ago)
    removed = thread_mail(@project, "<removed@n.fr>", sent_at: 1.day.ago)
    @project.project_emails.find_by(email: removed).update!(removed_at: Time.current)
    suggestion_for(@project, offre, title: "Signer")
    suggestion_for(@project, offre, title: "Relancer")
    suggestion_for(@project, offre, title: "Payer", status: "rejected")
    suggestion_for(@project, removed)

    assert_equal 2, Dashboard.new(@project, today: @today).pending_suggestions_count
  end

  private

  def task(title, **)
    @project.events.create!(kind: "task", status: "open", title:, **)
  end
end
