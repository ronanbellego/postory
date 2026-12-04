require "test_helper"

class SuggestionAssociationsTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "pauline@example.com",
      password: "Password-123!",
      confirmed_at: Time.current
    )

    @email = create_email("<email-1@example.com>")

    @analysis = EmailAnalysis.create!(
      email: @email,
      trigger_source: "automatic",
      status: "completed"
    )

    @project = Project.create!(title: "Achat appartement")
    @other_project = Project.create!(title: "Succession Martin")

    @document = Document.create!(
      project: @project,
      name: "Compromis.pdf",
      checksum: "checksum-compromis"
    )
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

  test "rejects an email that differs from its analysis email" do
    another_email = create_email("<email-2@example.com>")

    suggestion = Suggestion.new(
      valid_attributes.merge(email: another_email)
    )

    assert_not suggestion.valid?
    assert_includes suggestion.errors.attribute_names, :email
  end

  test "destroying an email destroys its suggestions" do
    suggestion = Suggestion.create!(valid_attributes)

    assert_difference("Suggestion.count", -1) do
      @email.destroy!
    end

    assert_not Suggestion.exists?(suggestion.id)
  end

  test "destroying a project destroys its suggestions" do
    suggestion = Suggestion.create!(
      valid_attributes.merge(
        project: @project,
        document: @document
      )
    )

    assert_difference("Suggestion.count", -1) do
      @project.destroy!
    end

    assert_not Suggestion.exists?(suggestion.id)
  end

  test "destroying a document preserves its suggestions" do
    suggestion = Suggestion.create!(
      valid_attributes.merge(
        project: @project,
        document: @document
      )
    )

    assert_no_difference("Suggestion.count") do
      @document.destroy!
    end

    assert_nil suggestion.reload.document_id
    assert_equal @project.id, suggestion.project_id
  end

  private

  def valid_attributes
    {
      email: @email,
      email_analysis: @analysis,
      kind: "event",
      source_type: "body",
      fingerprint: "association-test-fingerprint",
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
