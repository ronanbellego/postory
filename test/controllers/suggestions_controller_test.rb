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

  test "opens the suggestion prefilled with what the agent read (#40)" do
    get edit_project_suggestion_path(@project, @suggestion, return_to: "timeline")

    assert_response :success
    assert_select "dialog#edit-suggestion-title, dialog[aria-labelledby=edit-suggestion-title]" do
      assert_select "form[action=?]", project_suggestion_path(@project, @suggestion) do
        assert_select "input[name='event[title]'][value=?]", "Envoyer le RIB"
        assert_select "input[name='event[ends_on]'][value=?]", "2026-12-12"
        assert_select "input[name=return_to][value=timeline]"
        assert_select "input[type=submit][value=?]", "Ajouter à la Timeline"
      end
    end
  end

  test "prefills the phase proposed by the agent, written like the existing one (#197)" do
    @project.events.create!(kind: "event", title: "Offre de prêt", phase: "Financement")
    @suggestion.update!(payload: @suggestion.payload.merge("phase" => "financement"))

    get edit_project_suggestion_path(@project, @suggestion, return_to: "timeline")

    assert_select "input[name='event[phase]'][value=?]", "Financement"
  end

  test "accepts the corrected suggestion and comes back to the mail window (#40)" do
    assert_difference -> { @project.events.count }, 1 do
      patch project_suggestion_path(@project, @suggestion),
            params: { event: { title: "Envoyer le RIB au notaire", ends_on: "2026-12-15", phase: "Financement" } }
    end

    assert_redirected_to project_email_path(@project, @email)
    assert_equal "« Envoyer le RIB au notaire » a été ajoutée à la Timeline.", flash[:notice]
    event = @project.events.last
    assert_equal ["Envoyer le RIB au notaire", Date.new(2026, 12, 15), "Financement"], [event.title, event.ends_on, event.phase]
    assert_equal "accepted", @suggestion.reload.status
  end

  test "refreshes the Timeline after a correction made there (#40)" do
    patch project_suggestion_path(@project, @suggestion), params: { return_to: "timeline", event: { title: "Envoyer le RIB" } }

    assert_redirected_to project_events_path(@project)
  end

  test "shows the form again when the correction is invalid (#40)" do
    assert_no_difference -> { @project.events.count } do
      patch project_suggestion_path(@project, @suggestion), params: { event: { title: "" } }
    end

    assert_response :unprocessable_content
    assert_select ".tf-errors"
    assert_equal "pending", @suggestion.reload.status
  end

  test "corrects the tag and the note of an attached piece (#40)" do
    piece = @project.documents.create!(name: "Diagnostics.pdf", email: @email)
    suggestion = suggestion_for(@project, @email, kind: "document", title: "Diagnostics",
                                                  payload: { "filename" => "Diagnostics.pdf", "document_type" => "diagnostic" })
    suggestion.update!(document: piece)

    get edit_project_suggestion_path(@project, suggestion)
    assert_select "input[name='document[tag]'][value=diagnostic]"
    assert_select "input[type=submit][value=?]", "Ajouter à la Bibliothèque"

    patch project_suggestion_path(@project, suggestion), params: { document: { tag: "diagnostic", note: "DPE classe C" } }

    assert_equal "« Diagnostics.pdf » a été classée dans la Bibliothèque.", flash[:notice]
    assert_equal ["diagnostic", "DPE classe C"], [piece.reload.tag, piece.note]
  end

  test "does not edit a suggestion already decided or a piece without attachment (#40)" do
    decided = suggestion_for(@project, @email, title: "Signer", status: "accepted")
    cited = suggestion_for(@project, @email, kind: "document", title: "Offre", payload: { "filename" => "offre.pdf" })

    [decided, cited].each do |suggestion|
      get edit_project_suggestion_path(@project, suggestion)
      assert_redirected_to project_email_path(@project, @email)
      assert_equal "Cette suggestion ne peut plus être modifiée.", flash[:alert]
    end

    assert_no_difference -> { @project.events.count } do
      patch project_suggestion_path(@project, decided), params: { event: { title: "Signer" } }
    end
  end

  test "returns 404 for the suggestion of another user's project" do
    other_project = reading_project(User.create!(email: "paul@example.com", password: "Password-123!",
                                                 confirmed_at: Time.current))
    other = suggestion_for(other_project, thread_mail(other_project, "<2@n.fr>", sent_at: 1.day.ago))

    post accept_project_suggestion_path(other_project, other)

    assert_response :not_found
  end

  test "refusing a cited piece refuses its pending attachment, never an accepted one (#172)" do
    pending = @project.documents.create!(name: "DPE.pdf", email: @email, status: "pending")
    accepted = @project.documents.create!(name: "Compromis.pdf", email: @email)
    [pending, accepted].each do |piece|
      suggestion = suggestion_for(@project, @email, kind: "document", title: piece.name,
                                                    payload: { "filename" => piece.name })
      suggestion.update!(document: piece)
      post reject_project_suggestion_path(@project, suggestion)
    end

    assert_equal %w[rejected accepted], [pending.reload.status, accepted.reload.status]
  end

  test "accepting a cited piece adds its pending attachment to the Library (#172)" do
    piece = @project.documents.create!(name: "DPE.pdf", email: @email, status: "pending")
    suggestion = suggestion_for(@project, @email, kind: "document", title: "DPE", payload: { "filename" => "DPE.pdf" })
    suggestion.update!(document: piece)

    post accept_project_suggestion_path(@project, suggestion)

    assert_equal "accepted", piece.reload.status
  end
end
