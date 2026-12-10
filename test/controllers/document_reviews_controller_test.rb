require "test_helper"

class DocumentReviewsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    @piece = @project.documents.create!(name: "Offre.pdf", email: @email, status: "pending")
    sign_in @user
  end

  test "adds a pending attachment to the Library and comes back to the Timeline (#172)" do
    patch project_document_review_path(@project, @piece), params: { status: "accepted", return_to: "timeline" }

    assert_redirected_to project_events_path(@project)
    assert_equal "« Offre.pdf » a été ajoutée à la Bibliothèque.", flash[:notice]
    assert_equal [@piece], Library.new(@project).documents.to_a
  end

  test "refuses an attachment and comes back to the window of its mail (#172)" do
    patch project_document_review_path(@project, @piece), params: { status: "rejected" }

    assert_redirected_to project_email_path(@project, @email)
    assert_equal "rejected", @piece.reload.status
  end

  test "refuses an unknown decision, and the piece of another user's project (#172)" do
    patch project_document_review_path(@project, @piece), params: { status: "maybe" }
    assert_response :unprocessable_content

    other = Project.create!(title: "Autre")
    foreign = other.documents.create!(name: "Secret.pdf", status: "pending")
    patch project_document_review_path(other, foreign), params: { status: "accepted" }
    assert_response :not_found
    assert_equal "pending", foreign.reload.status
  end
end
