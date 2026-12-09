require "test_helper"

class SuggestionsControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    @suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })
    sign_in @user
  end

  test "adds a suggestion to the Timeline and comes back to the mail window" do
    assert_difference -> { @project.events.count }, 1 do
      post accept_project_suggestion_path(@project, @suggestion)
    end

    assert_redirected_to project_email_path(@project, @email)
    assert_equal "« Envoyer le RIB » a été ajoutée à la Timeline.", flash[:notice]
    assert_equal "accepted", @suggestion.reload.status
  end

  test "comes back to the Timeline when the suggestion was examined there, under its mail" do
    post accept_project_suggestion_path(@project, @suggestion), params: { return_to: "timeline" }
    assert_redirected_to project_events_path(@project)

    other = suggestion_for(@project, @email, title: "Appeler la banque")
    post reject_project_suggestion_path(@project, other), params: { return_to: "timeline" }
    assert_redirected_to project_events_path(@project)
    assert_equal "rejected", other.reload.status
  end

  test "accepts a cited piece from the Timeline and classifies its attachment in the Library (#175)" do
    piece = @project.documents.create!(name: "Diagnostics.pdf", email: @email)
    suggestion = suggestion_for(@project, @email, kind: "document", title: "Diagnostics",
                                                  payload: { "filename" => "Diagnostics.pdf", "document_type" => "diagnostic" })
    suggestion.update!(document: piece)

    post accept_project_suggestion_path(@project, suggestion), params: { return_to: "timeline" }

    assert_redirected_to project_events_path(@project)
    assert_equal "« Diagnostics.pdf » a été classée dans la Bibliothèque.", flash[:notice]
    assert_equal "diagnostic", piece.reload.tag
  end

  test "accepts a cited piece without attachment (#175)" do
    suggestion = suggestion_for(@project, @email, kind: "document", title: "Offre", payload: { "filename" => "offre.pdf" })

    post accept_project_suggestion_path(@project, suggestion)

    assert_equal "« Offre » a été acceptée.", flash[:notice]
    assert_equal "accepted", suggestion.reload.status
  end

  test "ignores any other return address" do
    post reject_project_suggestion_path(@project, @suggestion), params: { return_to: "https://exemple.fr" }

    assert_redirected_to project_email_path(@project, @email)
  end

  test "returns 404 for the suggestion of another user's project" do
    other_project = reading_project(User.create!(email: "paul@example.com", password: "Password-123!",
                                                 confirmed_at: Time.current))
    other = suggestion_for(other_project, thread_mail(other_project, "<2@n.fr>", sent_at: 1.day.ago))

    post accept_project_suggestion_path(other_project, other)

    assert_response :not_found
  end
end
