require "test_helper"

# Bouton « + » (#187) : ajouter un événement, exporter les données, actualiser les mails du projet
class ProjectActionsTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    sign_in @user
  end

  test "adds an event to the Timeline" do
    get new_project_event_path(@project, kind: "event")
    assert_select "dialog h2", "Ajouter un événement"
    assert_select "input[type=hidden][name='event[kind]'][value=event]"

    post project_events_path(@project), params: { event: { kind: "event", title: "Signature du compromis",
                                                           starts_on: "2026-12-15", phase: "Offre et compromis" } }

    event = @project.events.sole
    assert_equal ["event", nil, Date.new(2026, 12, 15), "Offre et compromis"],
                 [event.kind, event.status, event.starts_on, event.phase]
  end

  test "still adds a task by default" do
    get new_project_event_path(@project)
    assert_select "dialog h2", "Ajouter une tâche"

    post project_events_path(@project), params: { event: { title: "Envoyer le RIB", waiting: "0" } }

    assert_equal %w[task open], [@project.events.sole.kind, @project.events.sole.status]
  end

  test "offers to export the mails of the project in CSV or JSON" do
    get new_project_export_path(@project)

    assert_select "dialog h2", "Exporter les données"
    assert_select "a[href=?][data-turbo='false']", project_raw_emails_path(@project, format: :csv), text: /CSV/
    assert_select "a[href=?][data-turbo='false']", project_raw_emails_path(@project, format: :json), text: /JSON/
  end

  test "synchronizes the active mailboxes of the user that feed the project" do
    feeding = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @user.mail_accounts.create!(provider: "gmail", address: "autre@gmail.com", status: "active")
    @project.project_labels.create!(mail_account: feeding, gmail_label_id: "Label_1", name: "Achat")

    assert_enqueued_with(job: GmailSyncJob, args: [feeding]) { post project_sync_path(@project) }
    assert_enqueued_jobs 1, only: GmailSyncJob

    assert_redirected_to project_events_path(@project)
    assert_match "en cours d'actualisation", flash[:notice]
  end

  test "says to choose the Gmail labels first when no mailbox feeds the project" do
    assert_no_enqueued_jobs(only: GmailSyncJob) { post project_sync_path(@project) }

    assert_match "choisissez d'abord ses libellés Gmail", flash[:alert]
  end
end
