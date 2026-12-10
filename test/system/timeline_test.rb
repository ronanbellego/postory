require "application_system_test_case"

class TimelineTest < ApplicationSystemTestCase
  include ReadingTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")

    email = @user.emails.create!(message_id: "<offre@example.com>", from_address: "agence@lilas.example",
                                 from_name: "Julien Morel", subject: "Votre offre est acceptée",
                                 body_text: "Le vendeur accepte votre offre.", sent_at: 20.days.ago)
    ProjectEmail.create!(project: @project, email: email)
    @project.contacts.pending.update_all(status: "accepted") # contacts déjà validés (#172)
    @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: 10.days.ago,
                            phase: "Offre et compromis")
    @project.events.create!(kind: "task", title: "Envoyer les bulletins de salaire", ends_on: 5.days.from_now,
                            status: "open", phase: "Financement")
    sign_in @user
  end

  test "opens at the top of the page, even with a long history above today" do
    30.times { |i| @project.events.create!(kind: "event", title: "Étape #{i}", starts_on: (40 + i).days.ago) }
    page.driver.browser.manage.window.resize_to(1280, 700)
    visit project_events_path(@project)

    assert_selector ".tl-today"
    assert_equal 0, page.evaluate_script("window.scrollY")
  end

  test "shows only the chosen families, then everything again with a second click" do
    visit project_events_path(@project)
    assert_text "3 éléments affichés"
    assert_no_selector ".tl-chip[aria-pressed='true']"
    assert_no_button "Effacer les filtres"

    click_button "Mails"

    within(".tl-board") do
      assert_text "Votre offre est acceptée"
      assert_no_text "Signature du compromis"
    end
    assert_text "1 élément affiché sur 3"
    assert_selector "button[aria-pressed='true']", text: "Mails"

    # Les familles choisies s'additionnent
    click_button "Événements"
    assert_text "2 éléments affichés sur 3"

    click_button "Mails"
    click_button "Événements"
    assert_text "3 éléments affichés"
  end

  test "hides the suggestions of the agent, remembers it, then accepts them all (#41)" do
    email = @project.emails.first
    suggestion_for(@project, email, title: "Transmettre l'attestation", payload: { "due_at" => 3.days.from_now.to_date.iso8601 })
    suggestion_for(@project, email, title: "Rappeler le courtier")
    visit project_events_path(@project)

    assert_selector ".tl-suggestion", count: 2
    within(".tl-suggestions-bar") { click_button "Masquer" }
    assert_no_selector ".tl-suggestion"
    visit project_events_path(@project)
    assert_no_selector ".tl-suggestion"
    within(".tl-suggestions-bar") { click_button "Afficher" }
    assert_selector ".tl-suggestion", count: 2

    accept_confirm("Accepter les 2 suggestions de l'agent ?") do
      within(".tl-suggestions-bar") { click_button "Tout accepter" }
    end
    assert_text "2 suggestions acceptées."
    assert_no_selector ".tl-suggestions-bar"
    within(".tl-board") { assert_text "Transmettre l'attestation" }
    within(".tl-undated") { assert_text "Rappeler le courtier" } # sans échéance
  end

  test "shows only the chosen phases, mails having none" do
    visit project_events_path(@project)

    click_button "Financement"
    within(".tl-board") do
      assert_text "Envoyer les bulletins de salaire"
      assert_no_text "Signature du compromis"
      assert_no_text "Votre offre est acceptée"
    end

    click_button "Sans phase"
    within(".tl-board") { assert_text "Votre offre est acceptée" }
    assert_text "2 éléments affichés sur 3"
  end

  test "combines the lines of filters, and clears them with the search in one click" do
    visit project_events_path(@project)

    click_button "Événements"
    click_button "Financement"
    assert_text "Aucun élément ne correspond à la recherche ou aux filtres."

    click_button "Tout afficher"
    assert_text "3 éléments affichés"
    assert_no_selector ".tl-chip[aria-pressed='true']"

    click_button "Tâches"
    fill_in "Rechercher dans la Timeline", with: "bulletins"
    assert_text "1 élément affiché sur 3"

    click_button "Effacer les filtres"
    assert_text "3 éléments affichés"
    assert_field "Rechercher dans la Timeline", with: ""
    assert_no_button "Effacer les filtres"
  end

  test "shows the most recent first, history further down, without a sort button" do
    visit project_events_path(@project)

    assert_equal ["Envoyer les bulletins de salaire", "Aujourd'hui", "Signature du compromis", "Votre offre est acceptée"],
                 timeline_rows
    assert_no_button "Plus ancien en haut"
  end

  test "switches between the condensed and the calendar views" do
    visit project_events_path(@project)
    assert_selector ".tl-day", count: 4 # trois jours avec un élément, et aujourd'hui

    click_button "Calendrier"

    assert_selector ".ps-view[aria-pressed='true']", text: "Calendrier"
    assert_selector ".tl-day", count: 26 # du premier élément, il y a 20 jours, au dernier, dans 5 jours
    assert_selector ".tl-day-label", count: 26

    click_button "Condensée"

    assert_selector ".tl-day", count: 4
  end

  test "keeps only the bars of the chosen phases" do
    visit project_events_path(@project)
    assert_selector ".tl-bar", count: 2

    click_button "Offre et compromis"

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
    assert_selector ".ps-view[aria-pressed='true']", text: "Calendrier"

    click_button "Rouvrir « Envoyer les bulletins de salaire »"

    assert_button "Marquer « Envoyer les bulletins de salaire » comme faite"
    assert_no_selector ".tl-item--done"
  end

  test "filters tasks by status" do
    @project.events.create!(kind: "task", title: "Recevoir l'offre de prêt", starts_on: 3.days.ago, status: "open")
    @project.events.create!(kind: "task", title: "Signer le compromis", ends_on: 15.days.ago, status: "done")
    visit project_events_path(@project)
    assert_text "5 éléments affichés"

    # Choisir un statut ne garde que les tâches qui l'ont
    click_button "Terminées"
    within(".tl-board") do
      assert_text "Signer le compromis"
      assert_no_text "Recevoir l'offre de prêt"
      assert_no_text "Votre offre est acceptée"
    end
    assert_text "1 élément affiché sur 5"

    click_button "En cours"
    within(".tl-board") do
      assert_text "Recevoir l'offre de prêt"
      assert_text "Envoyer les bulletins de salaire"
    end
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

  test "edits a task in its details, like a row of the Annuaire" do
    visit project_events_path(@project)

    within(".tl-board") do
      find(".tl-summary-line", text: "Envoyer les bulletins de salaire").click
      click_on "Modifier"
      fill_in "Intitulé", with: "Envoyer les trois derniers bulletins"
      fill_in "Phase", with: "Banque"
      click_on "Enregistrer"
    end

    assert_text "« Envoyer les trois derniers bulletins » a été modifiée."
    assert_selector ".tl-item", text: /Envoyer les trois derniers bulletins.*Banque/m
  end
end
