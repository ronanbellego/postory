require "test_helper"

class SuggestionTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "pauline@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @email = create_email("<email-1@example.com>")

    @project = Project.create!(title: "Achat appartement")
    @other_project = Project.create!(title: "Succession Martin")

    @document = Document.create!(
      project: @project,
      name: "Compromis.pdf",
      checksum: "checksum-compromis"
    )
  end

  test "is valid with an email and without project or document" do
    suggestion = Suggestion.new(valid_attributes)

    assert suggestion.valid?, suggestion.errors.full_messages.inspect
  end

  test "uses default values when created" do
  suggestion = Suggestion.create!(
    valid_attributes.except(:payload, :evidence)
  )

  assert_equal "pending", suggestion.status
  assert_equal({}, suggestion.payload)
  assert_equal({}, suggestion.evidence)
  assert_equal({}, suggestion.source_reference)
end

  test "requires an email and a fingerprint" do
    suggestion = Suggestion.new(valid_attributes.except(:email, :fingerprint))

    assert_not suggestion.valid?
    assert_includes suggestion.errors.attribute_names, :email
    assert_includes suggestion.errors.attribute_names, :fingerprint
  end

  test "accepts only supported suggestion kinds" do
    Suggestion::KINDS.each do |kind|
      suggestion = Suggestion.new(valid_attributes.merge(kind: kind))
      assert suggestion.valid?, "#{kind} should be valid"
    end

    suggestion = Suggestion.new(valid_attributes.merge(kind: "contact"))

    assert_not suggestion.valid?
    assert_includes suggestion.errors.attribute_names, :kind
  end

  test "accepts only supported statuses" do
    Suggestion::STATUSES.each do |status|
      suggestion = Suggestion.new(valid_attributes.merge(status: status))
      assert suggestion.valid?, "#{status} should be valid"
    end

    suggestion = Suggestion.new(valid_attributes.merge(status: "unknown"))

    assert_not suggestion.valid?
  end

  test "accepts only supported source types" do
    Suggestion::SOURCE_TYPES.each do |source_type|
      suggestion = Suggestion.new(valid_attributes.merge(source_type: source_type))
      assert suggestion.valid?, "#{source_type} should be valid"
    end

    suggestion = Suggestion.new(valid_attributes.merge(source_type: "unknown"))

    assert_not suggestion.valid?
  end

  test "validates confidence between zero and one" do
    [0, 0.5, 1].each do |confidence|
      suggestion = Suggestion.new(valid_attributes.merge(confidence: confidence))
      assert suggestion.valid?, "#{confidence} should be valid"
    end

    [-0.01, 1.01].each do |confidence|
      suggestion = Suggestion.new(valid_attributes.merge(confidence: confidence))
      assert_not suggestion.valid?, "#{confidence} should be invalid"
    end
  end

  test "prevents duplicate fingerprints for the same email" do
    Suggestion.create!(valid_attributes)

    duplicate = Suggestion.new(valid_attributes)

    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :fingerprint
  end

  test "allows the same fingerprint for different emails" do
    Suggestion.create!(valid_attributes)

    another_email = create_email("<email-2@example.com>")
    another_suggestion = Suggestion.new(
      valid_attributes.merge(email: another_email)
    )

    assert another_suggestion.valid?, another_suggestion.errors.full_messages.inspect
  end

  test "allows a document associated with the same project" do
    suggestion = Suggestion.new(
      valid_attributes.merge(project: @project, document: @document)
    )

    assert suggestion.valid?, suggestion.errors.full_messages.inspect
  end

  test "requires a project when a document is associated" do
    suggestion = Suggestion.new(
      valid_attributes.merge(document: @document)
    )

    assert_not suggestion.valid?
    assert_includes suggestion.errors.attribute_names, :project
  end

  test "rejects a document belonging to another project" do
    suggestion = Suggestion.new(
      valid_attributes.merge(project: @other_project, document: @document)
    )

    assert_not suggestion.valid?
    assert_includes suggestion.errors.attribute_names, :document
  end

  private

  def valid_attributes
    {
      email: @email,
      kind: "event",
      source_type: "body",
      fingerprint: "suggestion-fingerprint-1",
      payload: { title: "Signature du compromis" },
      evidence: { excerpt: "La signature est prévue le 20 octobre." }
    }
  end

  def create_email(message_id)
    Email.create!(
      user: @user,
      message_id: message_id,
      from_address: "notaire@example.com"
    )
  end
end
