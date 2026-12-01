require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
  end

  test "redirects to sign in when logged out" do
    get project_events_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the events of the project" do
    @project.events.create!(kind: "milestone", title: "Signature chez le notaire")
    sign_in @user
    get project_events_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Timeline"
    assert_match "Signature chez le notaire", response.body
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_events_path(@other_project)

    assert_response :not_found
  end
end
