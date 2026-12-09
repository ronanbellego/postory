require "test_helper"

class DocumentReviewsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    @piece = @project.documents.create!(name: "Compromis.pdf", email: @email, status: "pending")
    sign_in @user
  end

  test "adds a pending piece to the Library and comes back to the dashboard (#172)" do
    patch project_document_review_path(@project, @piece), params: { status: "accepted", return_to: "dashboard" }

    assert_redirected_to project_path(@project)
    assert_equal "« Compromis.pdf » a été ajoutée à la Bibliothèque.", flash[:notice]
    assert_equal "accepted", @piece.reload.status
  end

  test "refuses a piece and comes back to the window of its mail (#172)" do
    patch project_document_review_path(@project, @piece), params: { status: "rejected" }

    assert_redirected_to project_email_path(@project, @email)
    assert_equal "« Compromis.pdf » a été refusée.", flash[:notice]
    assert_equal "rejected", @piece.reload.status
  end

  test "refuses any other decision" do
    patch project_document_review_path(@project, @piece), params: { status: "pending" }

    assert_response :unprocessable_content
    assert_equal "pending", @piece.reload.status
  end

  test "returns 404 for the piece of another user's project" do
    other = reading_project(User.create!(email: "max@example.com", password: "Password-123!"))
    piece = other.documents.create!(name: "Autre.pdf", status: "pending")

    patch project_document_review_path(@project, piece), params: { status: "accepted" }

    assert_response :not_found
    assert_equal "pending", piece.reload.status
  end
end
