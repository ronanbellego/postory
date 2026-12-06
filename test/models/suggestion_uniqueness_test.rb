require "test_helper"

class SuggestionUniquenessTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "pauline@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @email = Email.create!(
      user: @user,
      message_id: "<email-1@example.com>",
      from_address: "notaire@example.com"
    )

    @analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic",
      status: "completed"
    )
  end

  test "prevents duplicate fingerprints for the same analysis" do
    Suggestion.create!(valid_attributes)

    duplicate = Suggestion.new(valid_attributes)

    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :fingerprint
  end

  test "allows the same fingerprint for different analyses of the same email" do
    Suggestion.create!(valid_attributes)

    another_analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "manual",
      status: "completed"
    )

    another_suggestion = Suggestion.new(
      valid_attributes.merge(email_analysis: another_analysis)
    )

    assert another_suggestion.valid?,
           another_suggestion.errors.full_messages.inspect
  end

  private

  def valid_attributes
    {
      email: @email,
      email_analysis: @analysis,
      kind: "event",
      source_type: "body",
      fingerprint: "suggestion-fingerprint-1"
    }
  end
end
