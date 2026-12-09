require "application_system_test_case"

# Bouton « + » (#187) : ajouter un événement et une note sans quitter la vue
class ProjectActionsTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @project.events.create!(kind: "task", status: "open", title: "Envoyer le RIB", ends_on: 2.days.from_now)
    sign_in @user
  end

  test "adds an event to the Timeline from the plus button" do
    visit project_events_path(@project)

    click_button "Actions"
    click_link "Ajouter un événement"
    within("dialog[open]") do
      fill_in "Intitulé", with: "Signature du compromis"
      fill_in "Phase", with: "Offre et compromis"
      click_button "Ajouter l'événement"
    end

    assert_no_selector "dialog[open]"
    assert_current_path project_events_path(@project)
    within(".tl-board") { assert_text "Signature du compromis" }
  end

  test "adds a note to the Library from the plus button" do
    visit project_documents_path(@project)

    click_button "Actions"
    click_link "Ajouter une note"
    within("dialog[open]") do
      fill_in "Titre", with: "Appel avec la banque"
      fill_in "Texte", with: "Taux confirmé à 3,2 %."
      click_button "Ajouter la note"
    end

    assert_no_selector "dialog[open]"
    assert_selector ".lib-name", text: "Appel avec la banque"
  end
end
