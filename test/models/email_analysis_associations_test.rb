require "test_helper"

class EmailAnalysisAssociationsTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "pauline@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @email = Email.create!(
      user: @user,
      message_id: "<analysis-1@example.com>",
      from_address: "notaire@example.com"
    )
  end

  test "allows an analysis without a requesting user" do
    analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic"
    )

    assert_nil analysis.requested_by
  end

  test "associates a manual analysis with its requesting user" do
    analysis = EmailAnalysis.create!(
      email: @email,
      requested_by: @user,
      trigger_source: "manual"
    )

    assert_equal @user, analysis.requested_by
    assert_includes @user.requested_email_analyses, analysis
  end

  test "preserves multiple analyses for the same email" do
    first_analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic"
    )

    second_analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "manual",
      requested_by: @user
    )

    assert_equal 2, @email.email_analyses.count
    assert_includes @email.email_analyses, first_analysis
    assert_includes @email.email_analyses, second_analysis
  end

  test "destroys associated suggestions when an analysis is destroyed" do
    analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic"
    )

    suggestion = Suggestion.create!(
      email: @email,
      email_analysis: analysis,
      kind: "event",
      status: "pending",
      source_type: "body",
      fingerprint: "analysis-suggestion-1",
      payload: { title: "Signature du compromis" },
      evidence: { excerpt: "Signature prévue le 20 décembre." }
    )

    assert_difference("Suggestion.count", -1) do
      analysis.destroy!
    end

    assert_not Suggestion.exists?(suggestion.id)
  end
end
