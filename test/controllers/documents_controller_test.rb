require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "redirects to sign in when logged out" do
    get project_documents_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the documents of the project" do
    @project.documents.create!(name: "Compromis de vente.pdf")
    sign_in @user
    get project_documents_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Bibliothèque"
    assert_match "Compromis de vente.pdf", response.body
  end

  test "says when the library is empty" do
    sign_in @user
    get project_documents_path(@project)

    assert_match "La Bibliothèque est vide", response.body
    assert_select ".lib-search", 0
  end

  test "shows the number of pieces per file type" do
    create_pieces
    sign_in @user
    get project_documents_path(@project)

    assert_select ".lib-group--active", "Type de fichier"
    assert_select ".lib-shortcut", 2
    assert_select ".lib-shortcut", text: /PDF\s+2/
    assert_select ".lib-shortcut", text: /Lien\s+1/
  end

  test "switches the shortcuts to tags" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { group: "tag" }

    assert_select ".lib-group--active", "Étiquette"
    assert_select ".lib-shortcut", 3
    assert_select ".lib-shortcut", text: /Offre de prêt\s+1/
  end

  test "filters with a shortcut, combines it with another and removes it with a second click" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { file_types: ["lien"] }

    assert_select ".lib-item", 1
    assert_select ".lib-item .lib-name", "Annonce de l'appartement"
    assert_select "a.lib-shortcut.lib-chip--active[href=?]", project_documents_path(@project, group: "file_type")
    assert_select "a.lib-shortcut:not(.lib-chip--active)[href=?]",
                  project_documents_path(@project, group: "file_type", file_types: %w[lien pdf])
  end

  test "combines the search with filters from both groups" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "prêt", file_types: ["pdf"], tags: ["offre de prêt"] }

    assert_select ".lib-item", 1
    assert_select ".lib-item .lib-name", "Offre de prêt.pdf"
    assert_select ".lib-status", text: /1 pièce trouvée sur 3/
  end

  test "keeps the chosen filters when searching" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { file_types: ["pdf"], tags: ["offre de prêt"] }

    assert_select "form.lib-search input[type=hidden][name='file_types[]'][value='pdf']"
    assert_select "form.lib-search input[type=hidden][name='tags[]'][value='offre de prêt']"
  end

  test "lists the active filters, each removable in one click, and clears them all" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "offre", tags: ["offre de prêt"] }

    assert_select ".lib-active a.lib-remove", 2
    assert_select ".lib-active a.lib-remove[href=?]",
                  project_documents_path(@project, group: "file_type", tags: ["offre de prêt"])
    assert_select ".lib-active a.lib-remove[href=?]", project_documents_path(@project, q: "offre", group: "file_type")
    assert_select "a.lib-clear[href=?]", project_documents_path(@project, group: "file_type")
  end

  test "says when nothing matches" do
    create_pieces
    sign_in @user
    get project_documents_path(@project), params: { q: "testament" }

    assert_select ".lib-item", 0
    assert_match "Aucune pièce ne correspond", response.body
  end

  test "lists a piece once, whatever its number of versions, and finds it by a version name" do
    create_pieces
    @project.documents.create!(name: "Compromis signé.pdf", file_type: "pdf", original: @compromis)
    sign_in @user

    get project_documents_path(@project)
    assert_select ".lib-item", 3

    get project_documents_path(@project), params: { q: "signé" }
    assert_select ".lib-item .lib-name", "Compromis de vente.pdf"
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_documents_path(@other_project)

    assert_response :not_found
  end

  private

  def create_pieces
    @compromis = @project.documents.create!(name: "Compromis de vente.pdf", file_type: "pdf", tag: "contrat et acte",
                                            received_at: 2.days.ago)
    @project.documents.create!(name: "Offre de prêt.pdf", file_type: "pdf", tag: "offre de prêt",
                               received_at: 1.day.ago)
    @project.documents.create!(name: "Annonce de l'appartement", file_type: "lien", tag: "plans et photos")
  end
end
