require "test_helper"

class ProjectsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:pauline)
    @project = projects(:achat_maison)
    @other_project = projects(:succession_martin)
  end

  test "redirects to sign in when logged out" do
    get projects_path

    assert_redirected_to new_user_session_path
  end

  test "lists only the projects of the current user" do
    sign_in @user
    get projects_path

    assert_response :success
    assert_match "Achat de la maison", response.body
    assert_no_match "Succession Martin", response.body
  end

  test "sends a signed-in user from the root to their projects" do
    sign_in @user
    get root_path

    assert_response :success
    assert_select "h1", "Mes projets"
  end

  test "lists the most recently active project first" do
    newer = Project.create!(title: "Projet plus récent")
    newer.memberships.create!(user: @user, role: "owner")
    travel 1.minute do
      @project.events.create!(kind: "task", title: "Relancer la banque")
    end
    sign_in @user
    get projects_path

    assert_operator response.body.index("Achat de la maison"), :<, response.body.index("Projet plus récent")
  end

  test "shows the dashboard of a project" do
    sign_in @user
    get project_path(@project)

    assert_response :success
    assert_select "h1", "Tableau de bord"
    assert_select ".ps-menu-item[aria-current='page'] .ps-menu-title", "Achat de la maison"
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Tableau de bord"
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_path(@other_project)

    assert_response :not_found
  end
end
