require "test_helper"

class RawEmailsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @offre = @user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                  from_name: "Banque Martin", subject: "Offre de prêt", sent_at: 2.days.ago)
    @pub = @user.emails.create!(message_id: "<pub@example.com>", from_address: "promo@example.com",
                                subject: "Promotion de la semaine", sent_at: 1.day.ago)
    @project.project_emails.create!(email: @offre, source: "label")
    @project.project_emails.create!(email: @pub, source: "label", removed_at: Time.current)
    @offre.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                  result: { "amounts" => [{ "value" => 250_000 }], "events" => [{}, {}] })
  end

  test "redirects to sign in when logged out" do
    get project_raw_emails_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "returns 404 for another user's project" do
    other = Project.create!(title: "Projet d'un autre")
    sign_in @user
    get project_raw_emails_path(other)

    assert_response :not_found
  end

  test "lists the attached mails with what the agent found, and the count of every filter" do
    sign_in @user
    get project_raw_emails_path(@project)

    assert_response :success
    assert_select "h1", "Données brutes"
    assert_select ".raw-filters .lib-chip[aria-current='true']", text: /Tous les mails\s+1/
    assert_select ".raw-filters .lib-chip", text: /Retirés du projet\s+1/
    assert_select ".raw-row", count: 1
    assert_select ".raw-row a[href='#{project_email_path(@project, @offre)}'][data-turbo-frame='modal']", "Offre de prêt"
    assert_select ".raw-row .lib-badge", text: "2 événements"
    assert_select ".raw-row .lib-badge", text: "1 montant"
    assert_select ".raw-row", text: /Libellé Gmail/
    assert_select "a[href='#{project_raw_emails_path(@project, format: :csv)}']", text: /Exporter en CSV/
  end

  test "renders only the frame, under a second-level title, in the Tableau view of the Timeline (#206)" do
    sign_in @user
    get project_raw_emails_path(@project), headers: { "Turbo-Frame" => "raw_emails" }

    assert_response :success
    assert_select "section.ps-tile", 0
    assert_select "turbo-frame#raw_emails h2", "Données brutes"
    assert_select "turbo-frame#raw_emails .raw-row", 1
  end

  test "lists the removed mails with a button to put them back" do
    sign_in @user
    get project_raw_emails_path(@project, filter: "removed")

    assert_select ".raw-row", count: 1
    assert_select ".raw-row", text: /Promotion de la semaine/
    assert_select ".raw-row form[action='#{project_email_removal_path(@project, @pub)}'] " \
                  "input[name='_method'][value='delete']"
    assert_select "a[href='#{project_raw_emails_path(@project, filter: 'removed', format: :json)}']"
  end

  test "says so when a filter finds nothing" do
    sign_in @user
    get project_raw_emails_path(@project, filter: "pieces")

    assert_select ".raw-row", count: 0
    assert_select ".lib-empty", "Aucun mail du projet n'a de pièce jointe."
  end

  test "exports the filtered mails in CSV and in JSON" do
    sign_in @user
    get project_raw_emails_path(@project, format: :csv)

    assert_response :success
    assert_equal "text/csv", response.media_type
    assert_match(/attachment; filename="achat-appartement-donnees-brutes-\d{4}-\d{2}-\d{2}\.csv"/,
                 response.headers["Content-Disposition"])
    assert_includes response.body, '"Offre de prêt"'
    assert_not_includes response.body, "Promotion de la semaine"

    get project_raw_emails_path(@project, filter: "removed", format: :json)

    assert_response :success
    assert_equal ["Promotion de la semaine"], response.parsed_body["emails"].pluck("subject")
  end
end
