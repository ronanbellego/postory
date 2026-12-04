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

    private

    def valid_result
      JSON.parse(
        Rails.root.join("test/fixtures/ai/suggestion_builder_result.json").read
      )
    end
  end
end
