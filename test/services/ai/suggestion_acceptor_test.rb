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

    test "adds the attached piece to the Library with a known tag and the description (#175, #172)" do
      piece = @project.documents.create!(name: "Diagnostics.pdf", email: @email, status: "pending")
      suggestion = document_suggestion(piece, "diagnostic technique (fictif)", "DPE classe C.")

      assert_equal piece, accept(suggestion)
      assert_equal ["diagnostic", "DPE classe C.", "accepted"], [piece.reload.tag, piece.note, piece.status]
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

    private

    def accept(suggestion)
      SuggestionAcceptor.new(suggestion:, project: @project).call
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
