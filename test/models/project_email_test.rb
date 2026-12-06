require "test_helper"

class ProjectEmailTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @email = @user.emails.create!(message_id: "<1@example.com>", from_address: "a@b.fr")
  end

  test "does not require the user who added it" do
    assert ProjectEmail.create!(project: @project, email: @email).persisted?
  end

  test "attaches an email to a project only once" do
    ProjectEmail.create!(project: @project, email: @email)

    assert_not ProjectEmail.new(project: @project, email: @email).valid?
  end

  test "comes from a file unless a Gmail label attached it" do
    assert_equal "file", ProjectEmail.create!(project: @project, email: @email).source
    other = @user.emails.create!(message_id: "<2@example.com>", from_address: "a@b.fr")
    assert ProjectEmail.new(project: @project, email: other, source: "label").valid?
    link = ProjectEmail.new(project: @project, email: other, source: "boîte")
    assert_not link.valid?
    assert link.errors.of_kind?(:source, :inclusion)
  end

  test "stays in the project, but out of its mails, once removed by hand" do
    link = ProjectEmail.create!(project: @project, email: @email, removed_at: Time.current)

    assert_empty ProjectEmail.active
    assert_empty @project.emails
    assert_equal [link], @project.project_emails.to_a
  end
end
