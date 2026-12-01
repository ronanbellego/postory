require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "redirects to sign in when logged out" do
    get projects_path

    assert_redirected_to new_user_session_path
  end

  test "lists only the projects of the current user" do
    sign_in @user
    get projects_path

    assert_response :success
    assert_match "Achat appartement", response.body
    assert_no_match "Succession Martin", response.body
  end

  test "shows the dashboard of a project" do
    sign_in @user
    get project_path(@project)

    assert_response :success
    assert_select "h1", "Tableau de bord"
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", "Achat appartement"
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Tableau de bord"
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_path(@other_project)

    assert_response :not_found
  end
end
