require "application_system_test_case"

# Parcours 5 : trouver vite la pièce cherchée dans la Bibliothèque (#25) et retrouver ses versions (#26)
class LibraryTest < ApplicationSystemTestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @compromis = @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf",
                                            tag: "contrat et acte", received_at: 3.days.ago)
    @project.documents.create!(name: "Offre de prêt.pdf", file_type: "pdf", tag: "offre de prêt",
                               received_at: 2.days.ago)
    @project.documents.create!(name: "Annonce de l'appartement", file_type: "lien", tag: "plans et photos")
    sign_in @user
  end

  test "filters with a tag, shows its count and removes it with a second click" do
    visit project_documents_path(@project)

    assert_selector ".lib-chip", text: /PDF\s+2/
    assert_selector ".lib-chip", text: /Lien\s+1/
    assert_text "3 pièces sur 3"

    find(".lib-chip", text: "PDF").click
    assert_selector ".lib-chip[aria-current='true']", text: "PDF"
    assert_text "2 pièces sur 3"
    assert_no_selector ".lib-row", text: "Annonce de l'appartement"

    find(".lib-chip", text: "PDF").click
    assert_no_selector ".lib-chip[aria-current='true']"
    assert_text "3 pièces sur 3"
    assert_no_link "Effacer les filtres"
  end

  test "combines a tag, the search and a file type, keeps the cards view, then clears the filters" do
    visit project_documents_path(@project)

    click_link "Cartes"
    assert_selector ".ps-view[aria-current='true']", text: "Cartes"
    assert_selector ".lib-card", count: 3

    find(".lib-chip", text: "Offre de prêt").click
    assert_text "1 pièce sur 3"

    # Chaque clic charge une nouvelle page : on l'attend avant l'action suivante
    fill_in "q", with: "compromis"
    find("input[name=q]").send_keys(:enter)
    assert_text "Aucune pièce ne correspond à ces filtres."

    find(".lib-chip[aria-current='true']", text: "Offre de prêt").click
    assert_no_selector ".lib-chip[aria-current='true']"

    find(".lib-chip", text: "PDF").click
    assert_current_path(/file_type%5B%5D=pdf/)
    within(".lib-cards") do
      assert_selector ".lib-card", count: 1
      assert_selector ".lib-card-name", text: "Compromis de vente.pdf"
    end

    click_link "Effacer les filtres"
    assert_text "3 pièces sur 3"
    assert_equal "", find("input[name=q]").value
    assert_selector ".lib-card", count: 3
  end

  test "opens a piece and its versions in a window from its card" do
    visit project_documents_path(@project, view: "cards")

    find(".lib-card-link", text: "Compromis de vente.pdf").click

    within("dialog[open]") { assert_selector "h2", text: "Compromis de vente.pdf" }
    assert_current_path project_documents_path(@project, view: "cards")
  end

  test "unfolds the versions of a piece and opens a source mail in a window" do
    email = @user.emails.create!(message_id: "<compromis-signe@example.com>", from_address: "claire@etude-dubois.fr",
                                 from_name: "Claire Dubois", to_addresses: [@user.email],
                                 subject: "Compromis signé", sent_at: 1.day.ago)
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", original: @compromis,
                               note: "Version signée", received_at: 1.day.ago, email: email)
    visit project_documents_path(@project)

    assert_no_selector ".lib-version"
    find("button.lib-toggle[aria-label='Afficher les versions de « Compromis de vente.pdf »']").click
    assert_selector "button.lib-toggle[aria-expanded='true']"
    within(".lib-version-list") do
      assert_selector ".lib-version", count: 2
      assert_selector ".lib-version:first-child", text: /v2\s+en vigueur/
      assert_selector ".lib-version:first-child", text: "Version signée"
      assert_selector ".lib-version:last-child", text: "v1"
    end

    within(".lib-version:first-child") { click_link "Compromis signé" }
    within("dialog[open]") do
      assert_selector "h2", text: "Compromis signé"
      assert_text "Claire Dubois"
      find("button.ps-dialog-close[aria-label='Fermer']").click
    end
    # Le cadre est vidé à l'événement « close » ; visible: :all, car un <dialog> fermé est invisible
    assert_no_selector "turbo-frame#modal dialog", visible: :all
    assert_current_path project_documents_path(@project)

    # Un clic sur la ligne de la pièce replie ses versions
    # (ailleurs que sur son nom, qui ouvre la pièce dans le panneau)
    find(".lib-row", text: "Compromis de vente.pdf").find("td", text: "PDF").click
    assert_no_selector ".lib-version"
    assert_selector "button.lib-toggle[aria-expanded='false']"
  end

  test "opens a piece in the side panel with its preview, then an older version, and comes back" do
    plan = @project.documents.create!(name: "Plan de l'appartement.png", file_type: "image", tag: "plans et photos",
                                      received_at: 3.days.ago)
    corrige = @project.documents.create!(name: "Plan corrigé.png", original: plan, received_at: 1.day.ago)
    # Une image d'un pixel, que Chrome sans interface affiche
    pixel = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==")
    [plan, corrige].each do |document|
      document.file.attach(io: StringIO.new(pixel), filename: document.name, content_type: "image/png")
    end
    visit project_documents_path(@project)

    click_link "Plan de l'appartement.png"
    within("dialog.ps-side[open]") do
      assert_selector "h2", text: "Plan corrigé.png" # la version en vigueur
      assert_selector ".lib-preview--image img[src$='#{project_document_file_path(@project, corrige)}']"
      assert page.evaluate_script("document.querySelector('.lib-preview-image').naturalWidth").positive?
      assert_link "Nouvel onglet", href: project_document_file_path(@project, corrige)

      within(".dialog-list-item:last-child") { click_link "Ouvrir" }
      assert_selector "h2", text: "Plan de l'appartement.png"
      assert_selector ".lib-preview img[src$='#{project_document_file_path(@project, plan)}']"
      assert_selector ".dialog-list-item[aria-current='true']", text: "v1"

      click_button "Retour"
      assert_selector "h2", text: "Plan corrigé.png"
      find("button.ps-side-close").click
    end
    assert_no_selector "turbo-frame#modal dialog", visible: :all
    assert_current_path project_documents_path(@project)

    within("tr.lib-row", text: "Plan de l'appartement.png") { click_link "Ouvrir" }
    assert_selector "dialog.ps-side[open] h2", text: "Plan corrigé.png"
  end

  test "changes the tag of a piece on its row, like in the Annuaire, or cancels" do
    visit project_documents_path(@project)

    within(".lib-row", text: "Compromis de vente.pdf") do
      click_on "Modifier"
      fill_in "Étiquette de « Compromis de vente.pdf »", with: "justificatif"
      click_on "Annuler"
      assert_selector ".lib-badge", text: "Contrat et acte"

      click_on "Modifier"
      fill_in "Étiquette de « Compromis de vente.pdf »", with: "justificatif"
      click_on "Enregistrer"
    end

    assert_text "« Compromis de vente.pdf » est étiquetée « justificatif »."
    assert_selector ".lib-row", text: /Compromis de vente\.pdf.*Justificatif/
    assert_selector ".lib-chip", text: /Justificatif\s+1/
  end
end
