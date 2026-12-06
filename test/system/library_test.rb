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

  test "filters with a shortcut, shows its count and removes it with a second click" do
    visit project_documents_path(@project)

    assert_selector ".lib-chip", text: /PDF\s+2/
    assert_selector ".lib-chip", text: /Lien\s+1/
    assert_text "3 pièces sur 3"

    find(".lib-chip", text: "PDF").click
    assert_selector ".lib-chip--on", text: "PDF"
    assert_text "2 pièces sur 3"
    assert_no_selector ".lib-row", text: "Annonce de l'appartement"

    find(".lib-chip", text: "PDF").click
    assert_no_selector ".lib-chip--on"
    assert_text "3 pièces sur 3"
    assert_no_link "Effacer les filtres"
  end

  test "combines the tag shortcuts, the search and the file type, then clears them in one click" do
    visit project_documents_path(@project)

    click_link "Étiquette"
    assert_selector ".lib-seg--on", text: "Étiquette"
    find(".lib-chip", text: "Offre de prêt").click
    assert_text "1 pièce sur 3"

    fill_in "q", with: "compromis"
    click_button "Rechercher"
    assert_text "Aucune pièce ne correspond à ces filtres."

    # Chaque clic ou choix charge une nouvelle page : on l'attend avant l'action suivante. Sinon le
    # formulaire part de l'ancienne page (l'étiquette encore choisie) et Turbo annule la navigation en cours.
    find(".lib-chip--on", text: "Offre de prêt").click
    assert_no_selector ".lib-chip--on"

    # Changer de type applique le filtre sans bouton (contrôleur library-filters). « Aucune pièce » étant
    # déjà affiché, on attend la nouvelle page par son adresse.
    select "Lien", from: "file_type"
    assert_current_path(/file_type=lien/)
    assert_text "Aucune pièce ne correspond à ces filtres."
    assert_equal "lien", find("select[name=file_type]").value
    assert_equal "compromis", find("input[name=q]").value

    select "PDF", from: "file_type"
    assert_current_path(/file_type=pdf/)
    within(".lib-table") do
      assert_selector ".lib-row", count: 1
      assert_selector ".lib-name", text: "Compromis de vente.pdf"
    end

    click_link "Effacer les filtres"
    assert_text "3 pièces sur 3"
    assert_equal "", find("input[name=q]").value
    assert_equal "", find("select[name=file_type]").value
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
    find(".lib-row .lib-name", text: "Compromis de vente.pdf").click
    assert_no_selector ".lib-version"
    assert_selector "button.lib-toggle[aria-expanded='false']"
  end

  test "opens a piece in a new tab without leaving the library" do
    plan = @project.documents.create!(name: "Plan de l'appartement.png", file_type: "image", tag: "plans et photos")
    # Une image d'un pixel : Chrome sans interface l'affiche, alors qu'il télécharge les PDF
    pixel = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==")
    plan.file.attach(io: StringIO.new(pixel), filename: "plan.png", content_type: "image/png")
    visit project_documents_path(@project)

    tab = window_opened_by do
      within("tr.lib-row", text: "Plan de l'appartement.png") { click_link "Ouvrir" }
    end
    within_window(tab) do
      assert_current_path project_document_file_path(@project, plan)
      assert_selector "img"
    end
    tab.close

    assert_current_path project_documents_path(@project)
    assert_link "Télécharger", href: project_document_file_path(@project, plan, download: 1)
  end
end
