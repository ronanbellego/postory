require "test_helper"

class SuggestionAcceptancesControllerTest < ActionDispatch::IntegrationTest
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    @other = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago)
    @rib = suggestion_for(@project, @email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })
    @signature = suggestion_for(@project, @email, kind: "event", title: "Signature", payload: { "starts_at" => "2027-01-15" })
    @offre = suggestion_for(@project, @other, title: "Relire l'offre")
    sign_in @user
  end

  test "accepts every suggestion of a mail and comes back to the Timeline (#41)" do
    post project_suggestion_acceptances_path(@project), params: { email_id: @email.id, return_to: "timeline" }

    assert_redirected_to project_events_path(@project)
    assert_equal "2 suggestions acceptées.", flash[:notice]
    assert_equal %w[accepted accepted pending], [@rib, @signature, @offre].map { |suggestion| suggestion.reload.status }
  end

  test "accepts every suggestion of the Timeline, and says what remains to correct (#41)" do
    unreadable = suggestion_for(@project, @other, title: "Relancer", payload: { "due_at" => "bientôt" })

    post project_suggestion_acceptances_path(@project), params: { return_to: "timeline" }

    assert_redirected_to project_events_path(@project)
    assert_equal "3 suggestions acceptées ; 1 reste à corriger avec « Modifier ».", flash[:notice]
    assert_equal "pending", unreadable.reload.status
    assert_equal 3, @project.events.count
  end

  test "comes back to the mail window when accepted from it (#41)" do
    post project_suggestion_acceptances_path(@project), params: { email_id: @email.id }

    assert_redirected_to project_email_path(@project, @email)
  end

  test "leaves alone the suggestions under a mail removed from the project" do
    @project.project_emails.find_by!(email: @other).update!(removed_at: Time.current)

    post project_suggestion_acceptances_path(@project), params: { return_to: "timeline" }

    assert_equal "pending", @offre.reload.status
    assert_equal "2 suggestions acceptées.", flash[:notice]
  end

  test "cannot accept the suggestions of another user's project" do
    stranger = User.create!(email: "intrus@example.com", password: "Password-123!", confirmed_at: Time.current)
    sign_in stranger

    post project_suggestion_acceptances_path(@project), params: { return_to: "timeline" }

    assert_response :not_found
    assert_equal "pending", @rib.reload.status
  end

  test "also accepts the attachments waiting in the window of the mail (#172)" do
    piece = @project.documents.create!(name: "Offre.pdf", email: @email, status: "pending")
    second_piece = @project.documents.create!(name: "Mandat.pdf", email: @email, status: "pending")
    other_piece = @project.documents.create!(name: "Plan.pdf", email: @other, status: "pending")

    post project_suggestion_acceptances_path(@project), params: { email_id: @email.id }

    assert_equal "2 suggestions acceptées et 2 éléments validés.", flash[:notice]
    assert_equal %w[accepted accepted pending], [piece, second_piece, other_piece].map { |record| record.reload.status }
  end

  # #257 : la Timeline ne montre plus les pièces jointes à valider ; son « Tout accepter » les laisse
  test "leaves the attachments to validate when accepting from the Timeline" do
    piece = @project.documents.create!(name: "Offre.pdf", email: @email, status: "pending")

    post project_suggestion_acceptances_path(@project), params: { email_id: @email.id, return_to: "timeline" }

    assert_equal "pending", piece.reload.status
  end
end
