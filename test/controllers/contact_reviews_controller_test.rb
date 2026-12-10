require "test_helper"

class ContactReviewsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    @contact = @project.contacts.create!(name: "Julien Morel", address: "julien@agence.fr", status: "pending")
    sign_in @user
  end

  test "adds a contact to the Annuaire and notes the review (#172)" do
    patch project_contact_review_path(@project, @contact), params: { status: "accepted", return_to: "timeline" }

    assert_redirected_to project_events_path(@project)
    assert_equal "« Julien Morel » a été ajouté à l'Annuaire.", flash[:notice]
    assert_equal "accepted", @contact.reload.status
    assert_not_nil @contact.reviewed_at
    assert_includes Directory.new(@project).rows.map(&:contact), @contact
  end

  test "refuses a contact from the window of the mail and comes back to it (#172)" do
    patch project_contact_review_path(@project, @contact, email_id: @email.id), params: { status: "rejected" }

    assert_redirected_to project_email_path(@project, @email)
    assert_equal "rejected", @contact.reload.status
  end
end
