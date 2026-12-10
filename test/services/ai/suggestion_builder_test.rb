require "test_helper"

module Ai
  class SuggestionBuilderTest < ActiveSupport::TestCase
    include ReadingTestHelper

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

    # Synthèse, événements, tâches et pièces seulement (#230) : les échéances et montants d'une ancienne lecture
    # ne deviennent plus des suggestions
    test "creates suggestions from the events, tasks and documents only" do
      assert_difference "Suggestion.count", 3 do
        SuggestionBuilder.new(analysis: @analysis).call
      end

      kinds = @analysis.suggestions.pluck(:kind).sort
      assert_equal %w[document event task], kinds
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

      assert_equal 3, @analysis.suggestions.count
      assert_empty @analysis.suggestions.where(
        kind: %w[amount participant decision project_update open_question]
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

    test "does not propose an element twice in one reading, nor what was refused or is still pending (#230)" do
      project = project_of_the_mail
      suggestion_for(project, @email, title: "Signature du compromis", kind: "event", status: "rejected")
      suggestion_for(project, @email, title: "Envoyer le dossier au notaire", status: "pending")
      result = valid_result
      result["tasks"] << result["tasks"].first.merge("title" => "signature du Compromis !", "due_at" => "2027-02-01")
      @analysis.update!(result:)

      SuggestionBuilder.new(analysis: @analysis).call

      assert_equal ["document"], @analysis.suggestions.pluck(:kind)
    end

    test "turns an element of the Timeline modified by the mail into an update, not a duplicate (#230)" do
      project = project_of_the_mail
      signature = project.events.create!(kind: "event", title: "Signature du compromis",
                                         starts_on: Date.new(2026, 10, 1))
      task = project.events.create!(kind: "task", title: "Préparer les pièces", status: "open", phase: "Achat")
      result = valid_result
      result["tasks"].first.merge!("existing_id" => task.id, "status" => "completed", "phase" => "Autre")
      @analysis.update!(result:)

      SuggestionBuilder.new(analysis: @analysis).call

      update = @analysis.suggestions.find_by!(event: signature)
      assert_equal({ "starts_on" => ["2026-10-01", "2026-10-20"] }, update.proposed_changes)
      assert_equal({ "status" => %w[open done] }, @analysis.suggestions.find_by!(event: task).proposed_changes)
      assert_equal 2, project.events.count
    end

    test "proposes nothing when the mail changes nothing to the element of the Timeline (#230)" do
      project = project_of_the_mail
      project.events.create!(kind: "event", title: "Signature du compromis", starts_on: Date.new(2026, 10, 20))

      SuggestionBuilder.new(analysis: @analysis).call

      assert_nil @analysis.suggestions.find_by(kind: "event")
    end

    test "computes a fingerprint that ignores what changes from one reading to the next" do
      task = { "title" => "Envoyer le dossier ", "due_at" => "2026-10-15", "confidence" => 0.9, "evidence" => "a" }

      assert_equal Suggestion.fingerprint_for("task", task),
                   Suggestion.fingerprint_for("task", task.merge("title" => "envoyer  le dossier", "confidence" => 0.4,
                                                                 "evidence" => "b", "description" => "c"))
      assert_not_equal Suggestion.fingerprint_for("task", task),
                       Suggestion.fingerprint_for("task", task.merge("due_at" => "2026-10-20"))
    end

    private

    def project_of_the_mail
      project = Project.create!(title: "Achat appartement")
      project.project_emails.create!(email: @email, source: "label")
      @analysis.update!(project:)
      project
    end

    def valid_result
      JSON.parse(
        Rails.root.join("test/fixtures/ai/suggestion_builder_result.json").read
      )
    end
  end
end
