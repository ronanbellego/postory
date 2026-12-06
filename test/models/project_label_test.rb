require "test_helper"

class ProjectLabelTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @project = Project.create!(title: "Achat appartement")
  end

  test "links a Gmail label of a mailbox to a project, by its Gmail identifier" do
    label = @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_12", name: "Appartement")

    assert_equal [label], @account.project_labels.to_a
  end

  test "requires the Gmail identifier of the label" do
    label = @project.project_labels.new(mail_account: @account, name: "Appartement")

    assert_not label.valid?
    assert label.errors.of_kind?(:gmail_label_id, :blank)
  end

  test "keeps a label once per project and mailbox, but lets it serve several projects" do
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_12")
    other = Project.create!(title: "Succession")

    assert_not @project.project_labels.new(mail_account: @account, gmail_label_id: "Label_12").valid?
    assert other.project_labels.new(mail_account: @account, gmail_label_id: "Label_12").valid?
  end

  test "goes away with its project or its mailbox" do
    @project.project_labels.create!(mail_account: @account, gmail_label_id: "Label_12")
    Project.create!(title: "Succession").project_labels.create!(mail_account: @account, gmail_label_id: "Label_7")

    assert_difference -> { ProjectLabel.count }, -1 do
      @project.destroy!
    end
    assert_difference -> { ProjectLabel.count }, -1 do
      @account.destroy!
    end
  end
end
