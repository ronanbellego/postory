require "test_helper"

class EmailAnalysisTest < ActiveSupport::TestCase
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

  test "uses default values when created" do
    analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic"
    )

    assert_equal "queued", analysis.status
    assert_equal({}, analysis.result)
    assert_equal({}, analysis.context_snapshot)
  end

  test "requires an email" do
    analysis = EmailAnalysis.new(trigger_source: "automatic")

    assert_not analysis.valid?
    assert_includes analysis.errors.attribute_names, :email
  end

  test "accepts supported trigger sources" do
    EmailAnalysis::TRIGGER_SOURCES.each do |source|
      analysis = EmailAnalysis.new(
        email: @email,
        trigger_source: source
      )

      assert analysis.valid?, "#{source} should be valid"
    end
  end

  test "rejects unsupported trigger sources" do
    analysis = EmailAnalysis.new(
      email: @email,
      trigger_source: "unknown"
    )

    assert_not analysis.valid?
    assert_includes analysis.errors.attribute_names, :trigger_source
  end

  test "accepts supported statuses" do
    EmailAnalysis::STATUSES.each do |status|
      analysis = EmailAnalysis.new(
        email: @email,
        trigger_source: "automatic",
        status: status
      )

      assert analysis.valid?, "#{status} should be valid"
    end
  end

  test "rejects unsupported statuses" do
    analysis = EmailAnalysis.new(
      email: @email,
      trigger_source: "automatic",
      status: "unknown"
    )

    assert_not analysis.valid?
    assert_includes analysis.errors.attribute_names, :status
  end
end
