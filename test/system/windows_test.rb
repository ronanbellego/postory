require "application_system_test_case"

# Règle de clic commune à toutes les vues (#126) : dans sa vue native, un élément se déplie ; ailleurs, il s'ouvre
# dans une fenêtre sur la page en cours, et un élément lié s'ouvre dans la même fenêtre. Les autres points d'entrée
# des fenêtres (Bibliothèque, Annuaire, fiche contact) sont couverts par library_test et directory_test.
class WindowsTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "claire@etude-dubois.fr",
                                  from_name: "Claire Dubois", subject: "Projet de compromis",
                                  body_text: "Veuillez trouver le projet de compromis.", sent_at: 10.days.ago)
    ProjectEmail.create!(project: @project, email: @email)
    @project.contacts.pending.update_all(status: "accepted") # contacts déjà validés (#172)
    @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf", tag: "contrat et acte",
                               received_at: 10.days.ago, email: @email)
    @signature = @project.events.create!(kind: "event", title: "Signature du compromis", starts_on: 3.days.ago,
                                         email: @email)
    sign_in @user
  end

  test "opens a mail of the Timeline in a window, then its attachment in the same window" do
    visit project_events_path(@project)

    find(".tl-mail-link", text: "Projet de compromis").click
    within("dialog[open]") do
      assert_selector "h2", text: "Projet de compromis"
      assert_text "Veuillez trouver le projet de compromis."
      click_link "Compromis de vente.pdf"
    end
    within("dialog[open]") do
      assert_selector "h2", text: "Compromis de vente.pdf"
      assert_link "Voir dans la Bibliothèque"
      find("button.ps-dialog-close").click
    end

    assert_no_selector "turbo-frame#modal dialog", visible: :all
    assert_current_path project_events_path(@project)
  end

  test "opens the source mail of an event in a window, without leaving the Timeline" do
    visit project_events_path(@project)

    find("summary", text: "Signature du compromis").click
    click_link "Projet de compromis"

    within("dialog[open]") do
      assert_selector "h2", text: "Projet de compromis"
      assert_no_link "Voir dans la Timeline" # le mail ne renvoie plus à la Timeline (#241)
    end
    assert_current_path project_events_path(@project)
  end

  test "opens an event by its address in a window, and goes back to the Timeline when closed" do
    visit project_event_path(@project, @signature)

    within("dialog[open]") do
      assert_selector "h2", text: "Signature du compromis"
      assert_link "Projet de compromis"
      find("button.ps-dialog-close").click
    end

    assert_current_path project_events_path(@project)
    assert_selector ".tl-title", text: "Signature du compromis"
  end

  test "opens windows in the side panel, and forms in a centered sheet" do
    visit project_events_path(@project)
    find(".tl-mail-link", text: "Projet de compromis").click
    assert_selector "dialog.ps-side[open] .ps-side-sheet"
    find("dialog[open] button.ps-dialog-close").click
    assert_no_selector "dialog[open]"

    visit new_project_event_path(@project)
    assert_selector "dialog.ps-dialog[open]"
    assert_no_selector "dialog.ps-side"
  end

  test "covers the tabs with the panel, its round close button on its left, and closes it on a click outside" do
    page.driver.browser.manage.window.resize_to(1440, 900)
    visit project_events_path(@project)
    link = find(".tl-mail-link", text: "Projet de compromis")
    link.scroll_to(:center)
    # Les onglets descendent en arrivant dans le projet (#189) : on les mesure une fois posés, et une fois la police
    # chargée (avec celle de secours, plus large, ils se recentrent ensuite de quelques pixels)
    page.evaluate_async_script("Promise.all([document.fonts.ready, ...document.querySelector('.ps-tabs')" \
                               ".getAnimations().map((a) => a.finished)]).then(() => arguments[0](true))")
    tabs = rect(".ps-tabs")
    link.click
    assert_selector "dialog.ps-side[open]"

    # Le panneau glisse de 24 px à l'ouverture : on mesure une fois l'animation finie
    page.evaluate_async_script("Promise.all(document.querySelector('dialog[open] .ps-side-sheet')" \
                               ".getAnimations().map((a) => a.finished)).then(() => arguments[0](true))")
    sheet = rect("dialog[open] .ps-side-sheet")
    closer = rect("dialog[open] .ps-side-close")
    assert_in_delta tabs["left"], sheet["left"], 1 # le panneau part du bord gauche des onglets et les masque
    assert_operator closer["right"], :<=, sheet["left"] # le bouton est à gauche du panneau
    assert_in_delta tabs["top"] + (tabs["height"] / 2), closer["top"] + (closer["height"] / 2), 1
    assert_equal 48, closer["width"].round

    back = page.evaluate_script("document.querySelector('dialog[open] .ps-side-back').hidden")
    assert back # rien à quoi revenir

    # Un clic hors du panneau le ferme
    page.driver.browser.action.move_to_location(200, 500).click.perform
    assert_no_selector "dialog[open]"
  end

  private

  def rect(selector)
    page.evaluate_script("(() => { const r = document.querySelector(#{selector.to_json}).getBoundingClientRect(); " \
                         "return { left: r.left, right: r.right, top: r.top, height: r.height, width: r.width } })()")
  end
end
