require "test_helper"

class ContactsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:pauline)
    @project = projects(:achat_maison)
    @other_project = projects(:succession_martin)
  end

  test "redirects to sign in when logged out" do
    get project_contacts_path(@project)

    assert_redirected_to new_user_session_path
  end

  test "lists the contacts of the project" do
    @project.contacts.create!(name: "Claire Dubois", address: "claire@etude.example")
    sign_in @user
    get project_contacts_path(@project)

    assert_response :success
    assert_select "nav[aria-label='Vues du projet'] a[aria-current='page']", "Annuaire"
    assert_match "Claire Dubois", response.body
  end

  test "falls back to the address when the name is blank" do
    @project.contacts.create!(name: "", organization: "", address: "contact@diag.example")
    sign_in @user
    get project_contacts_path(@project)

    assert_select ".list-group-item strong", "contact@diag.example"
    assert_select ".list-group-item .text-muted", 0
  end

  test "returns 404 for a project of another user" do
    sign_in @user
    get project_contacts_path(@other_project)

    assert_response :not_found
  end
end
