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
end
