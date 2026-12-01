require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "redirects to sign in when logged out" do
    get project_events_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the events of the project" do
    @project.events.create!(kind: "event", title: "Signature chez le notaire")
    sign_in @user
    get project_events_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Timeline"
    assert_match "Signature chez le notaire", response.body
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_events_path(@other_project)

    assert_response :not_found
  end

  test "shows mails, events and tasks on one timeline, with a single today marker" do
    travel_to Date.new(2026, 12, 1) do
      email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                   from_name: "Julien Morel", subject: "Votre offre est acceptée",
                                   sent_at: Time.zone.parse("2026-10-02 18:12"))
      ProjectEmail.create!(project: @project, email: email)
      @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: "2026-10-20",
                              phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: "2026-12-05", status: "open",
                              phase: "Financement")
      sign_in @user

      get project_events_path(@project)

      assert_equal ["Votre offre est acceptée", "Signature du compromis", "Envoyer le RIB"],
                   css_select(".tl-item .tl-title").map { |title| title.text.strip }
      assert_select ".tl-day", 65, "one line per day, from October 2nd to December 5th"
      assert_select ".tl-day--empty", 62
      assert_select ".tl-today", 1
      assert_select ".tl-day--today[data-date='2026-12-01'] .tl-today", text: /Aujourd'hui · 1 déc\./
      assert_select ".tl-item--task .tl-badge", "À faire"
      assert_select ".tl-item--mail time[datetime='2026-10-02']", "2 oct."
      assert_select ".tl-board[data-view='condensed']"
    end
  end

  test "draws one bar per phase, on the left of the timeline" do
    travel_to Date.new(2026, 12, 1) do
      @project.events.create!(kind: "event", title: "Offre", starts_on: "2026-11-02", phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Rétractation", starts_on: "2026-11-03", ends_on: "2026-11-10",
                              phase: "Offre et compromis")
      @project.events.create!(kind: "task", title: "Prêt", starts_on: "2026-11-12", phase: "Financement")
      sign_in @user

      get project_events_path(@project)

      assert_select ".tl-bar", 2
      assert_select ".tl-bar[data-phase='Offre et compromis'][data-row-start='1'][data-row-end='9']", text: "Offre et compromis"
      assert_select ".tl-bar[data-phase='Financement'][data-row-start='11'][data-row-end='11']"
      assert_select ".tl-item--event .tl-phase.tl-c0", "Offre et compromis"
      assert_select ".tl-item--task .tl-phase.tl-c1", "Financement"
    end
  end

  test "shows the details of a mail when unfolded" do
    email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "notaire@etude.example",
                                 from_name: "Claire Dubois", to_addresses: ["lea@example.com"],
                                 subject: "Projet de compromis", body_text: "Veuillez trouver ci-joint le projet.",
                                 sent_at: Time.zone.parse("2026-10-14 10:30"))
    ProjectEmail.create!(project: @project, email: email)
    @project.documents.create!(name: "Compromis.pdf", email: email)
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-item--mail details .tl-detail" do
      assert_select "dd", text: /Claire Dubois/
      assert_select "dd", "lea@example.com"
      assert_select ".tl-excerpt", text: /Veuillez trouver ci-joint le projet/
      assert_select ".tl-documents li", "Compromis.pdf"
    end
  end

  test "lists undated elements apart" do
    @project.events.create!(kind: "task", title: "Choisir le déménageur")
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-undated .tl-title", "Choisir le déménageur"
    assert_select ".tl-board", 0
  end

  test "explains when the timeline is empty" do
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-empty"
    assert_select ".tl-today", 0
    assert_select ".tl-board", 0
  end
end
