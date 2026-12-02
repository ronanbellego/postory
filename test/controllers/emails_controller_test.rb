require "test_helper"

class EmailsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "pauline@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @other_project = Project.create!(title: "Succession Martin")
    @email = @user.emails.create!(message_id: "<compromis@example.com>", from_address: "notaire@etude.example",
                                  from_name: "Me Bernard", to_addresses: ["pauline@example.com"],
                                  subject: "Compromis corrigé", body_text: "Bonjour,\n\nVoici le compromis.",
                                  sent_at: Time.zone.parse("2026-10-17 16:05"))
  end

  test "redirects to sign in when logged out" do
    @project.project_emails.create!(email: @email)
    get project_email_path(@project, @email)

    assert_redirected_to new_user_session_path
  end

  test "shows a mail attached to the project in a window" do
    @project.project_emails.create!(email: @email)
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
    assert_select "turbo-frame#modal dialog.ps-dialog h2", "Compromis corrigé"
    assert_select ".mail-facts", text: /Me Bernard.*notaire@etude\.example/m
    assert_select ".mail-facts", text: /Compromis corrigé\.pdf/
    assert_select ".mail-body", text: /Voici le compromis\./
  end

  test "shows the source mail of a piece even when the mail is not attached to the project" do
    @project.documents.create!(name: "Compromis corrigé.pdf", email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :success
  end

  test "returns 404 for a mail of another project" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@project, @email)

    assert_response :not_found
  end

  test "returns 404 for a project of another user" do
    @other_project.project_emails.create!(email: @email)
    sign_in @user
    get project_email_path(@other_project, @email)

    assert_response :not_found
  end
end
