require "test_helper"

class EventsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:pauline)
    @project = projects(:achat_maison)
    @other_project = projects(:succession_martin)
  end

  test "redirects to sign in when logged out" do
    get project_events_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the events of the project, in French" do
    @project.events.create!(kind: "milestone", title: "Signature chez le notaire", starts_on: Date.new(2026, 12, 1))
    sign_in @user
    get project_events_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Timeline"
    assert_match "Signature chez le notaire", response.body
    assert_match "Jalon", response.body
    assert_match "01/12/2026", response.body
    assert_no_match "milestone", response.body
  end

  test "shows a placeholder for an event without title" do
    @project.events.create!(kind: "todo", title: "")
    sign_in @user
    get project_events_path(@project)

    assert_select ".list-group-item strong", "Sans titre"
    assert_match "Action à faire", response.body
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_events_path(@other_project)

    assert_response :not_found
  end
end
