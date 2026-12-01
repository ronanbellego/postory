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

      assert_select ".tl-list > li", 4
      assert_select ".tl-item", 3
      assert_select ".tl-today", 1
      assert_select ".tl-list > li:nth-child(1).tl-item--mail .tl-title", "Votre offre est acceptée"
      assert_select ".tl-list > li:nth-child(2).tl-item--event .tl-title", "Signature du compromis"
      assert_select ".tl-list > li:nth-child(3).tl-today", text: /Aujourd'hui · 1 déc\./
      assert_select ".tl-list > li:nth-child(4).tl-item--task .tl-title", "Envoyer le RIB"
      assert_select ".tl-item--task .tl-badge", "À faire"
      assert_select ".tl-item--event .tl-phase", "Offre et compromis"
      assert_select ".tl-item--mail time[datetime='2026-10-02']", "2 oct."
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

    assert_select ".tl-list--undated .tl-title", "Choisir le déménageur"
  end

  test "explains when the timeline is empty" do
    sign_in @user

    get project_events_path(@project)

    assert_select ".tl-empty"
    assert_select ".tl-today", 0
  end
end
