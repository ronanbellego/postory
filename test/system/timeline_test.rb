require "application_system_test_case"

class TimelineTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")

    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                 from_name: "Julien Morel", subject: "Votre offre est acceptée",
                                 body_text: "Le vendeur accepte votre offre.", sent_at: 20.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: 10.days.ago,
                            phase: "Offre et compromis")
    @project.events.create!(kind: "task", title: "Envoyer les bulletins de salaire", ends_on: 5.days.from_now,
                            status: "open", phase: "Financement")
    sign_in @user
  end

  test "hides and shows a family" do
    visit project_events_path(@project)
    assert_text "3 éléments affichés"

    click_button "Mails"

    assert_no_text "Votre offre est acceptée"
    assert_text "2 éléments affichés sur 3"
    assert_selector "button[aria-pressed='false']", text: "Mails"

    click_button "Mails"

    assert_text "Votre offre est acceptée"
    assert_text "3 éléments affichés"
  end

  test "hides a phase, mails having none" do
    visit project_events_path(@project)

    click_button "Financement"
    within(".tl-board") do # le bandeau « À surveiller », au-dessus, garde la tâche (#175)
      assert_no_text "Envoyer les bulletins de salaire"
      assert_text "Signature du compromis"
    end

    click_button "Sans phase"
    assert_no_text "Votre offre est acceptée"
    assert_text "1 élément affiché sur 3"
  end

  test "offers to show everything again when nothing matches" do
    visit project_events_path(@project)

    click_button "Mails"
    click_button "Événements"
    click_button "Tâches"
    assert_text "Aucun élément ne correspond à la recherche ou aux filtres."

    click_button "Tout afficher"

    assert_text "3 éléments affichés"
    assert_no_text "Aucun élément ne correspond à la recherche ou aux filtres."
  end

  test "reverses the order, the today marker moving along" do
    visit project_events_path(@project)
    assert_equal ["Votre offre est acceptée", "Signature du compromis", "Aujourd'hui", "Envoyer les bulletins de salaire"],
                 timeline_rows

    click_button "Plus ancien en haut"

    assert_button "Plus récent en haut"
    assert_equal ["Envoyer les bulletins de salaire", "Aujourd'hui", "Signature du compromis", "Votre offre est acceptée"],
                 timeline_rows
  end

  test "switches between the condensed and the calendar views" do
    visit project_events_path(@project)
    assert_selector ".tl-day", count: 4 # trois jours avec un élément, et aujourd'hui

    click_button "Calendrier"

    assert_selector ".tl-view[aria-pressed='true']", text: "Calendrier"
    assert_selector ".tl-day", count: 26 # du premier élément, il y a 20 jours, au dernier, dans 5 jours
    assert_selector ".tl-day-label", count: 26

    click_button "Condensée"

    assert_selector ".tl-day", count: 4
  end

  test "hides the bar of a hidden phase" do
    visit project_events_path(@project)
    assert_selector ".tl-bar", count: 2

    click_button "Financement"

    assert_selector ".tl-bar", count: 1
    assert_no_selector ".tl-bar", text: "Financement"
  end

  test "checks a task from its dot, keeping the search, the filters and the view" do
    visit project_events_path(@project)
    click_button "Calendrier"
    fill_in "Rechercher dans la Timeline", with: "bulletins"
    assert_text "1 élément affiché sur 3"

    click_button "Marquer « Envoyer les bulletins de salaire » comme faite"

    assert_selector ".tl-item--done .tl-title", text: "Envoyer les bulletins de salaire"
    assert_button "Rouvrir « Envoyer les bulletins de salaire »"
    assert_field "Rechercher dans la Timeline", with: "bulletins"
    assert_text "1 élément affiché sur 3"
    assert_selector ".tl-view[aria-pressed='true']", text: "Calendrier"

    click_button "Rouvrir « Envoyer les bulletins de salaire »"

    assert_button "Marquer « Envoyer les bulletins de salaire » comme faite"
    assert_no_selector ".tl-item--done"
  end

  test "filters tasks by status" do
    @project.events.create!(kind: "task", title: "Attente : Offre de prêt", starts_on: 3.days.ago, status: "open")
    @project.events.create!(kind: "task", title: "Signer le compromis", ends_on: 15.days.ago, status: "done")
    visit project_events_path(@project)
    assert_text "5 éléments affichés"

    click_button "Terminées"
    within(".tl-board") { assert_no_text "Signer le compromis" }

    click_button "En attente"
    within(".tl-board") { assert_no_text "Offre de prêt" }
    assert_text "Envoyer les bulletins de salaire"
    assert_text "Votre offre est acceptée", normalize_ws: true
    assert_text "3 éléments affichés sur 5"
  end

  test "searches without minding case or accents" do
    visit project_events_path(@project)

    fill_in "Rechercher dans la Timeline", with: "SIGNATURE"
    assert_text "1 élément affiché sur 3"
    within(".tl-board") { assert_text "Signature du compromis" }

    fill_in "Rechercher dans la Timeline", with: "julien morel"
    within(".tl-board") { assert_text "Votre offre est acceptée" }

    fill_in "Rechercher dans la Timeline", with: "deménagement"
    assert_text "Aucun élément ne correspond à la recherche ou aux filtres."

    click_button "Tout afficher"
    assert_field "Rechercher dans la Timeline", with: ""
    assert_text "3 éléments affichés"
  end

  test "unfolds the details of an event" do
    visit project_events_path(@project)
    assert_no_selector ".tl-item--event .tl-detail dt", text: "Phase"

    find(".tl-item--event summary").click

    assert_selector ".tl-item--event .tl-detail dt", text: "Phase"
  end

  private

  # Titres des éléments et repère « Aujourd'hui », dans l'ordre où ils apparaissent à l'écran
  def timeline_rows
    evaluate_script(<<~JS)
      Array.from(document.querySelectorAll(".tl-item:not([hidden]) .tl-title, .tl-today"))
        .filter((el) => el.offsetParent !== null)
        .sort((a, b) => a.getBoundingClientRect().top - b.getBoundingClientRect().top)
        .map((el) => (el.classList.contains("tl-today") ? "Aujourd'hui" : el.textContent.trim()))
    JS
  end
end
