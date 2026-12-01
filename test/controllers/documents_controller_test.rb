require "test_helper"

class DocumentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:pauline)
    @project = projects(:achat_maison)
    @other_project = projects(:succession_martin)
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

  test "puts documents without a received date last" do
    @project.documents.create!(name: "Note sans date")
    @project.documents.create!(name: "Offre de prêt.pdf", received_at: 2.days.ago)
    sign_in @user
    get project_documents_path(@project)

    assert_select ".list-group-item strong" do |names|
      assert_equal ["Offre de prêt.pdf", "Note sans date"], names.map(&:text)
    end
  end

  test "does not show a lone separator when the tag is blank" do
    @project.documents.create!(name: "Plan.pdf", tag: "")
    sign_in @user
    get project_documents_path(@project)

    assert_select ".list-group-item .text-muted", 0
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_documents_path(@other_project)

    assert_response :not_found
  end
end
