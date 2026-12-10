require "test_helper"

module Ai
  class SuggestionAcceptorTest < ActiveSupport::TestCase
    include ReadingTestHelper

    setup do
      @project = reading_project
      @email = thread_mail(@project, "<1@n.fr>", sent_at: 1.day.ago)
    end

    test "adds a task to the Timeline" do
      suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })

      event = accept(suggestion)

      assert_equal ["task", "Envoyer le RIB", Date.new(2026, 12, 12), "open"],
                   [event.kind, event.title, event.ends_on, event.status]
      assert_equal "accepted", suggestion.reload.status
    end

    test "notes the creation in the history of the element, with the mail it comes from (#230)" do
      user = User.create!(email: "suivi@example.com", password: "Password-123!", confirmed_at: Time.current)
      suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB")

      event = SuggestionAcceptor.new(suggestion:, project: @project, user:).call

      change = event.event_changes.sole
      assert_equal ["created", user, suggestion, @email], [change.action, change.user, change.suggestion, change.email]
    end

    test "updates the element of the Timeline instead of adding a duplicate, and notes the change (#230)" do
      task = @project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: Date.new(2027, 1, 15),
                                     status: "open")
      suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB",
                                                    payload: { "changes" => { "ends_on" => %w[2027-01-15 2027-01-22],
                                                                              "status" => %w[open done] } })
      suggestion.update!(event: task)

      assert_no_difference("Event.count") { assert_equal task, accept(suggestion) }

      assert_equal [Date.new(2027, 1, 22), "done"], [task.reload.ends_on, task.status]
      change = task.event_changes.sole
      assert_equal ["updated", suggestion, @email], [change.action, change.suggestion, change.email]
      assert_equal({ "ends_on" => %w[2027-01-15 2027-01-22], "status" => %w[open done] }, change.field_changes)
    end

    test "gives the event the phase proposed by the agent, written like the existing one (#197)" do
      @project.events.create!(kind: "event", title: "Signature", phase: "Financement")
      task = suggestion_for(@project, @email, title: "Envoyer le RIB", payload: { "phase" => " financement " })
      event = suggestion_for(@project, @email, title: "Signature de l'acte", kind: "event",
                                               payload: { "phase" => "Signature  de l'acte" })
      without = suggestion_for(@project, @email, title: "Appeler la banque", payload: { "phase" => nil })

      assert_equal "Financement", accept(task).phase
      assert_equal "Signature de l'acte", accept(event).phase
      assert_nil accept(without).phase
    end

    test "classifies the attached piece in the Library with a known tag and the description (#175)" do
      piece = @project.documents.create!(name: "Diagnostics.pdf", email: @email)
      suggestion = document_suggestion(piece, "diagnostic technique (fictif)", "DPE classe C.")

      assert_equal piece, accept(suggestion)
      assert_equal ["diagnostic", "DPE classe C."], [piece.reload.tag, piece.note]
      assert_equal "accepted", suggestion.reload.status
    end

    test "never overwrites the tag or the note of the piece, nor invents a tag (#175)" do
      tagged = @project.documents.create!(name: "Compromis.pdf", email: @email, tag: "justificatif", note: "Ma note")
      accept(document_suggestion(tagged, "contrat et acte", "Projet de compromis."))
      assert_equal ["justificatif", "Ma note"], [tagged.reload.tag, tagged.note]

      untagged = @project.documents.create!(name: "Lettre.pdf", email: @email)
      accept(document_suggestion(untagged, "courrier divers", nil))
      assert_equal [nil, nil], [untagged.reload.tag, untagged.note]
    end

    test "only records the acceptance of a piece without attachment or of an amount (#175)" do
      cited = suggestion_for(@project, @email, kind: "document", title: "Offre", payload: { "filename" => "offre.pdf" })
      amount = suggestion_for(@project, @email, kind: "amount", title: "Prix", payload: { "amount" => 250_000 })

      assert_no_difference -> { @project.events.count } do
        assert_nil accept(cited)
        assert_nil accept(amount)
      end
      assert_equal %w[accepted accepted], [cited.reload.status, amount.reload.status]
    end

    test "refuses a suggestion already decided, or of another project" do
      decided = suggestion_for(@project, @email, title: "Signer", status: "rejected")
      assert_raises(SuggestionAcceptor::InvalidSuggestion) { accept(decided) }

      other = reading_project(User.create!(email: "max@example.com", password: "Password-123!"))
      foreign = suggestion_for(other, thread_mail(other, "<2@n.fr>", sent_at: 1.day.ago))
      assert_raises(SuggestionAcceptor::InvalidSuggestion) { accept(foreign) }
    end

    test "adds the corrected event to the Timeline and keeps what the agent proposed (#40)" do
      suggestion = suggestion_for(@project, @email, kind: "event", title: "Signature",
                                                    payload: { "starts_at" => "2027-01-15" })

      event = accept(suggestion, title: "Signature de l'acte", starts_on: "2027-01-20", ends_on: "",
                                 phase: "Signature", contact_id: "")

      assert_equal ["event", "Signature de l'acte", Date.new(2027, 1, 20), nil, "Signature", @email],
                   [event.kind, event.title, event.starts_on, event.ends_on, event.phase, event.email]
      suggestion.reload
      assert_equal "accepted", suggestion.status
      assert_equal "Signature", suggestion.payload["title"]
      assert_equal({ "title" => "Signature de l'acte", "starts_on" => "2027-01-20", "phase" => "Signature" },
                   suggestion.corrections)
    end

    test "records no correction when the form is sent unchanged (#40)" do
      suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })

      accept(suggestion, title: "Envoyer le RIB", ends_on: "2026-12-12", phase: "", contact_id: "")

      assert_empty suggestion.reload.corrections
    end

    test "lets the user date a task whose date the agent could not read (#40)" do
      unreadable = suggestion_for(@project, @email, title: "Signer", payload: { "due_at" => "fin du mois" })
      assert_raises(SuggestionAcceptor::InvalidSuggestion) { accept(unreadable) }

      task = accept(unreadable, title: "Signer", ends_on: "2026-12-31")
      assert_equal Date.new(2026, 12, 31), task.ends_on
    end

    test "saves nothing when the correction is invalid (#40)" do
      suggestion = suggestion_for(@project, @email, title: "Envoyer le RIB")

      assert_no_difference -> { @project.events.count } do
        assert_raises(ActiveRecord::RecordInvalid) { accept(suggestion, title: " ") }
      end
      assert_equal "pending", suggestion.reload.status
    end

    test "classifies the piece with the corrected tag and note, even over its own (#40)" do
      piece = @project.documents.create!(name: "Compromis.pdf", email: @email, tag: "justificatif", note: "Ma note")

      accept(document_suggestion(piece, "contrat et acte", "Projet de compromis."), tag: "contrat et acte", note: "Signé")

      assert_equal ["contrat et acte", "Signé"], [piece.reload.tag, piece.note]
    end

    private

    def accept(suggestion, **corrections)
      SuggestionAcceptor.new(suggestion:, project: @project, corrections:).call
    end

    def document_suggestion(piece, type, description)
      suggestion = suggestion_for(@project, @email, kind: "document", title: piece.name,
                                                    payload: { "filename" => piece.name, "document_type" => type,
                                                               "description" => description }.compact)
      suggestion.update!(document: piece)
      suggestion
    end
  end
end
