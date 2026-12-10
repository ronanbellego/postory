require "application_system_test_case"

# Fenêtre de l'assistant de recherche, au-dessus de la barre de conversation
class SearchAssistantTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    sign_in @user
    visit project_events_path(@project)
  end

  test "closes the assistant window by its button, by Escape and by a click outside it (#212)" do
    open_assistant
    within(".ps-assistant-panel") { click_button "Fermer l'assistant" }
    assert_no_selector ".ps-assistant-panel"

    open_assistant
    find("body").send_keys(:escape)
    assert_no_selector ".ps-assistant-panel"

    open_assistant
    find("h1", text: "Timeline").click
    assert_no_selector ".ps-assistant-panel"
  end

  test "keeps the window open when clicking inside it (#212)" do
    open_assistant

    find(".ps-assistant-header strong").click
    fill_in "Poser une question sur les emails et documents", with: "Quand signe-t-on ?"

    assert_selector ".ps-assistant-panel"
  end

  private

  def open_assistant
    click_button "Conversations précédentes"
    assert_selector ".ps-assistant-panel", text: "Aucune conversation précédente."
  end
end
