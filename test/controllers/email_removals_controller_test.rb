require "test_helper"

class EmailRemovalsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
    @email = @user.emails.create!(message_id: "<pub@example.com>", from_address: "promo@example.com",
                                  subject: "Promotion de la semaine", sent_at: 1.day.ago)
    @link = @project.project_emails.create!(email: @email, source: "label")
    @piece = @project.documents.create!(name: "Catalogue.pdf", email: @email)
  end

  test "redirects to sign in when logged out" do
    post project_email_removal_path(@project, @email)

    assert_redirected_to new_user_session_path
    assert_nil @link.reload.removed_at
  end

  test "returns 404 for another user's project" do
    other = Project.create!(title: "Projet d'un autre")
    other.project_emails.create!(email: @email)
    sign_in @user
    post project_email_removal_path(other, @email)

    assert_response :not_found
  end

  test "returns 404 for a mail that is only the source of a piece" do
    source = @user.emails.create!(message_id: "<source@example.com>", from_address: "notaire@example.com")
    @project.documents.create!(name: "Acte.pdf", email: source)
    sign_in @user
    post project_email_removal_path(@project, source)

    assert_response :not_found
  end

  test "removes the mail from the project, keeps its pieces, and goes back to the page it came from" do
    sign_in @user
    post project_email_removal_path(@project, @email), headers: { "HTTP_REFERER" => project_events_path(@project) }

    assert_redirected_to project_events_path(@project)
    assert_equal "« Promotion de la semaine » a été retiré de ce projet.", flash[:notice]
    assert @link.reload.removed_at
    assert_not_includes @project.emails, @email
    assert_includes @project.documents, @piece
  end

  test "keeps the first removal date when the mail is removed twice" do
    @link.update!(removed_at: 2.days.ago)
    sign_in @user

    assert_no_changes -> { @link.reload.removed_at } do
      post project_email_removal_path(@project, @email)
    end
    assert_redirected_to project_raw_emails_path(@project, filter: "removed")
  end

  test "puts a removed mail back in the project" do
    @link.update!(removed_at: 1.day.ago)
    sign_in @user
    delete project_email_removal_path(@project, @email)

    assert_redirected_to project_raw_emails_path(@project)
    assert_equal "« Promotion de la semaine » est de nouveau dans ce projet.", flash[:notice]
    assert_nil @link.reload.removed_at
    assert_includes @project.emails, @email
  end
end
