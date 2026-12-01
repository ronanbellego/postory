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

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_documents_path(@other_project)

    assert_response :not_found
  end
end
