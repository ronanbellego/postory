require "test_helper"

class EmailsControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
    @email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "notaire@etude.example",
                                  from_name: "Me Bernard", to_addresses: ["pauline@example.com"],
                                  subject: "Compromis corrigé", body_text: "Bonjour,\n\nVoici le compromis.",
                                  sent_at: Time.zone.parse("2026-10-17 16:05"))
  end

  test "redirects to sign in when logged out" do
    @project.project_emails.create!(email: @email)
    get project_email_path(@project, @email)

    assert_redirected_to new_user_session_path
  end

  test "shows a mail attached to the project in a window" do
    @project.project_emails.create!(email: @email)
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-dialog h2", "Compromis corrigé"
    assert_select ".mail-facts", text: /Me Bernard.*notaire@etude\.example/m
    assert_select ".mail-facts", text: /Compromis corrigé\.pdf/
    assert_select ".mail-body", text: /Voici le compromis\./
  end

  test "shows the source mail of a piece even when the mail is not attached to the project" do
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
  end

  test "analyzes the mail in the context of the open project" do
    @project.project_emails.create!(email: @email)
    sign_in @user

    assert_enqueued_jobs(1, only: AnalyzeEmailJob) { post analyze_project_email_path(@project, @email) }

    assert_equal [@project.id], @email.email_analyses.pluck(:project_id)
  end

  test "does not show the analysis made in the context of another project, nor its suggestion buttons" do
    [@project, @other_project].each { |project| project.project_emails.create!(email: @email) }
    @email.email_analyses.create!(project: @other_project, trigger_source: "automatic", status: "completed",
                                  summary: "Résumé tiré de la succession")
    mine = @email.email_analyses.create!(trigger_source: "automatic", status: "completed", summary: "Résumé ancien",
                                         created_at: 1.day.ago)
    mine.suggestions.create!(email: @email, kind: "task", status: "pending", source_type: "body", fingerprint: "a",
                             payload: { "title" => "Relancer la banque" })
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis", /Résumé ancien/
    assert_select ".mail-analysis", text: /succession/, count: 0
    assert_select ".mail-suggestion", /Relancer la banque/
    assert_select ".mail-suggestion form", 0
  end

  test "shows the agent's suggestions with French labels and dates" do
    @project.project_emails.create!(email: @email)
    analysis = @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                             summary: "Le notaire fixe la signature.")
    analysis.suggestions.create!(email: @email, project: @project, kind: "event", status: "pending",
                                 source_type: "body", fingerprint: "e",
                                 payload: { "title" => "Signature", "starts_at" => "2026-10-20" })
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis-header button", "Relire"
    assert_select ".mail-suggestion-kind", "Événement"
    assert_select ".mail-suggestion-status--pending", "À examiner"
    assert_select ".mail-suggestion", /20 octobre 2026/
    assert_select ".mail-suggestion-actions button.ps-pill--dark", "Ajouter à la Timeline"
  end

  test "offers a first reading when the agent has not read the mail" do
    @project.project_emails.create!(email: @email)
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-analysis", /L'agent n'a pas encore lu ce mail/
    assert_select ".mail-analysis-header button", "Faire lire par l'agent"
  end

  test "returns 404 for a mail of another project" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :not_found
  end

  test "returns 404 for a project of another user" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@other_project, @email)

    assert_response :not_found
  end

  test "links each attachment to its window and the attached mail to the Timeline" do
    @project.project_emails.create!(email: @email)
    piece = @project.documents.create!(name: "Compromis.pdf", file_type: "pdf", email: @email)
    sign_in @user

    get project_email_path(@project, @email)

    assert_select ".mail-pieces a[href=?]", project_document_path(@project, piece), "Compromis.pdf"
    assert_select ".dialog-elsewhere a[href=?][data-turbo-frame='_top']",
                  project_events_path(@project, anchor: "timeline-mail-#{@email.id}"), "Voir dans la Timeline"
  end

end
