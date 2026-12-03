require "application_system_test_case"

class AddTaskTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @project.contacts.create!(name: "Claire Dubois", organization: "Étude Dubois", address: "claire@etude.example")
    @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: 10.days.ago,
                            phase: "Offre et compromis")
    sign_in @user
  end

  test "adds an action from the + menu, without leaving the Timeline" do
    visit project_events_path(@project)
    click_button "Calendrier"

    open_add_task_window
    fill_in "Intitulé", with: "Envoyer le RIB au notaire"
    fill_in "Échéance", with: 5.days.from_now.to_date
    select "Claire Dubois · Étude Dubois", from: "Interlocuteur"
    fill_in "Phase", with: "Offre et compromis"
    click_button "Ajouter la tâche"

    assert_no_selector "dialog[open]"
    assert_text "« Envoyer le RIB au notaire » a été ajoutée à la Timeline."
    within(".tl-board") { assert_selector ".tl-item--task .tl-title", text: "Envoyer le RIB au notaire" }
    assert_selector ".tl-view[aria-pressed='true']", text: "Calendrier"
  end

  test "adds a waiting, with the fields of a waiting" do
    visit project_events_path(@project)

    open_add_task_window
    assert_no_field "Demandé le"
    choose "Attente"
    assert_field "Demandé le"
    fill_in "Intitulé", with: "Offre de prêt définitive"
    fill_in "Réponse attendue le", with: 10.days.from_now.to_date
    click_button "Ajouter la tâche"

    assert_selector ".tl-item[data-status='waiting'] .tl-title", text: "Offre de prêt définitive"
    assert_equal "Attente : Offre de prêt définitive", @project.events.find_by!(kind: "task").title
  end

  test "keeps the window open and shows what is missing" do
    visit project_events_path(@project)

    open_add_task_window
    page.execute_script("document.querySelector('#event_title').removeAttribute('required')")
    click_button "Ajouter la tâche"

    within("dialog[open]") { assert_text "Intitulé doit être rempli(e)" }
  end

  test "closes the window with Escape and opens it again" do
    visit project_events_path(@project)

    open_add_task_window
    find("dialog[open]").send_keys(:escape)
    # Le cadre est vidé à l'événement « close », juste après la fermeture : on l'attend avant de rouvrir.
    # visible: :all, car un <dialog> fermé est invisible : sans cela, l'attente s'arrête dès la fermeture
    assert_no_selector "turbo-frame#modal dialog", visible: :all

    open_add_task_window
    assert_selector "dialog[open]", text: "Ajouter une tâche"
  end

  private

  def open_add_task_window
    click_button "Actions"
    click_link "Ajouter une tâche"
    assert_selector "dialog[open]", text: "Ajouter une tâche"
  end
end
