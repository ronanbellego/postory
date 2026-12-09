require "test_helper"

module Ai
  class SuggestionBuilderTest < ActiveSupport::TestCase
    setup do
      user = User.create!(
        email: "suggestions@example.com",
        password: "Password-123!",
        confirmed_at: Time.current
      )

      @email = Email.create!(
        user: user,
        message_id: "<suggestions@example.com>",
        from_address: "notaire@example.com"
      )

      @analysis = EmailAnalysis.create!(
        email: @email,
        trigger_source: "manual",
        status: "completed",
        provider: "openai",
        model: "test-model",
        prompt_version: "global_v1",
        result: valid_result
      )
    end

    test "creates suggestions from the five supported result categories" do
      assert_difference "Suggestion.count", 5 do
        SuggestionBuilder.new(analysis: @analysis).call
      end

      kinds = @analysis.suggestions.pluck(:kind).sort
      assert_equal %w[amount document event task task], kinds
    end

    test "preserves evidence, source reference and confidence" do
      SuggestionBuilder.new(analysis: @analysis).call

      suggestion = @analysis.suggestions.find_by!(kind: "event")

      assert_equal "body", suggestion.source_type
      assert_equal "email_body", suggestion.source_reference["source"]
      assert_equal "email-42", suggestion.source_reference["reference"]
      assert_equal "La signature est prévue le 20 octobre.",
                   suggestion.evidence["excerpt"]
      assert_equal BigDecimal("0.95"), suggestion.confidence
      assert_equal "openai", suggestion.provider
      assert_equal "test-model", suggestion.model
      assert_equal "global_v1", suggestion.prompt_version
      assert_equal "pending", suggestion.status
    end

    test "does not duplicate suggestions when called again" do
      builder = SuggestionBuilder.new(analysis: @analysis)
      builder.call

      assert_no_difference "Suggestion.count" do
        builder.call
      end
    end

    test "does not convert contextual result categories into suggestions" do
      SuggestionBuilder.new(analysis: @analysis).call

      assert_equal 5, @analysis.suggestions.count
      assert_empty @analysis.suggestions.where(
        kind: %w[participant decision project_update open_question]
      )
    end

    test "gives the suggestions to the project of the analysis, even for a mail in several projects" do
      projects = Array.new(2) { |i| Project.create!(title: "Projet #{i}") }
      projects.each { |project| project.project_emails.create!(email: @email, source: "label") }
      @analysis.update!(project: projects.last)

      SuggestionBuilder.new(analysis: @analysis).call

      assert_equal [projects.last.id], @analysis.suggestions.distinct.pluck(:project_id)
    end

    test "does not propose again what a previous reading of the thread already proposed to the project" do
      project = Project.create!(title: "Achat appartement")
      project.project_emails.create!(email: @email, source: "label")
      @analysis.update!(project:)
      SuggestionBuilder.new(analysis: @analysis).call
      @analysis.suggestions.find_by!(kind: "event").update!(status: "accepted")

      reread = valid_result
      reread["events"].first.merge!("confidence" => 0.7, "evidence" => "Autre extrait", "description" => "Reformulé")
      reread["tasks"] << reread["tasks"].first.merge("title" => "Relancer la banque")
      again = EmailAnalysis.create!(email: @email, project:, trigger_source: "automatic", status: "completed",
                                    result: reread)

      assert_difference("Suggestion.count", 1) { SuggestionBuilder.new(analysis: again).call }
      assert_equal ["Relancer la banque"], again.suggestions.map { |suggestion| suggestion.payload["title"] }
      assert_equal "accepted", project.suggestions.find_by!(kind: "event").status
    end

    test "computes a fingerprint that ignores what changes from one reading to the next" do
      task = { "title" => "Envoyer le dossier ", "due_at" => "2026-10-15", "confidence" => 0.9, "evidence" => "a" }

      assert_equal Suggestion.fingerprint_for("task", task),
                   Suggestion.fingerprint_for("task", task.merge("title" => "envoyer  le dossier", "confidence" => 0.4,
                                                                 "evidence" => "b", "description" => "c"))
      assert_not_equal Suggestion.fingerprint_for("task", task),
                       Suggestion.fingerprint_for("task", task.merge("due_at" => "2026-10-20"))
    end

    test "does not propose what is already in the Timeline under the same title and date (#172)" do
      project = Project.create!(title: "Achat appartement")
      project.project_emails.create!(email: @email, source: "label")
      @analysis.update!(project:)
      project.events.create!(kind: "event", title: "Signature du Compromis.", starts_on: Date.new(2026, 10, 20))
      project.events.create!(kind: "task", title: "Envoyer le dossier") # sans date des deux côtés
      project.events.create!(kind: "task", title: "Transmettre les justificatifs", ends_on: Date.new(2026, 10, 30))

      SuggestionBuilder.new(analysis: @analysis).call

      # L'échéance diffère : la tâche est proposée ; les deux autres sont déjà dans la Timeline
      assert_equal ["Transmettre les justificatifs"],
                   @analysis.suggestions.where(kind: %w[event task]).map { |suggestion| suggestion.payload["title"] }
    end

    private

    def valid_result
      JSON.parse(
        Rails.root.join("test/fixtures/ai/suggestion_builder_result.json").read
      )
    end
  end
end
