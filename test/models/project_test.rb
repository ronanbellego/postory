require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  test "requires a title" do
    project = Project.new

    assert_not project.valid?
    assert project.errors.of_kind?(:title, :blank)
  end

  test "lists its attached mails, without those removed by hand" do
    project = Project.create!(title: "Achat appartement")
    user = User.create!(email: "lea@example.com", password: "Password-123!")
    kept = user.emails.create!(message_id: "<1@x>", from_address: "a@b.fr", sent_at: 2.days.ago)
    removed = user.emails.create!(message_id: "<2@x>", from_address: "a@b.fr", sent_at: 1.day.ago)
    ProjectEmail.create!(project:, email: kept)
    ProjectEmail.create!(project:, email: removed, removed_at: Time.current)

    assert_equal [kept], project.emails.to_a
    assert_equal 2, project.project_emails.count
    assert_equal kept.sent_at.to_i, Project.last_mail_dates([project])[project.id].to_i
  end

  test "destroys its dependent records" do
    project = Project.create!(title: "Achat appartement")
    project.contacts.create!(address: "notaire@etude.fr")
    project.events.create!(kind: "event", title: "Signature")

    assert_difference -> { Contact.count + Event.count }, -2 do
      project.destroy
    end
  end

  test "knows the date of the last mail of each project" do
    user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    with_mails = Project.create!(title: "Achat appartement")
    without = Project.create!(title: "Succession")
    [["<1@x>", 3.days.ago], ["<2@x>", 1.day.ago]].each do |message_id, sent_at|
      email = user.emails.create!(message_id: message_id, from_address: "a@b.fr", sent_at: sent_at)
      ProjectEmail.create!(project: with_mails, email: email)
    end

    dates = Project.last_mail_dates([with_mails, without])

    assert_in_delta 1.day.ago, dates[with_mails.id], 1.second
    assert_nil dates[without.id]
  end

  test "is shared as soon as another member has access, and archived by its status" do
    project = Project.create!(title: "Achat appartement")
    2.times do |i|
      user = User.create!(email: "u#{i}@example.com", password: "Password-123!", confirmed_at: Time.current)
      project.memberships.create!(user: user, role: i.zero? ? "owner" : "member")
      assert_equal i.positive?, project.reload.shared?
    end

    assert_not project.archived?
    project.update!(status: "archived")
    assert project.archived?
  end

  test "keeps the title short" do
    assert Project.new(title: "x" * 121).invalid?
  end

  test "replaces the Gmail labels of a mailbox, leaving those of the other mailboxes, and returns the added ones" do
    project = Project.create!(title: "Achat appartement")
    lea = User.create!(email: "lea-labels@example.com", password: "Password-123!")
    marc = User.create!(email: "marc-labels@example.com", password: "Password-123!")
    mine = lea.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    theirs = marc.mail_accounts.create!(provider: "gmail", address: "marc@gmail.com", status: "active")
    project.project_labels.create!(mail_account: mine, gmail_label_id: "Label_1", name: "Ancien nom")
    project.project_labels.create!(mail_account: mine, gmail_label_id: "Label_2", name: "Banque")
    project.project_labels.create!(mail_account: theirs, gmail_label_id: "Label_2", name: "Banque de Marc")

    added = project.choose_labels(mine, [GmailLabelLister::Label.new(id: "Label_1", name: "Appartement", threads_total: 4),
                                         GmailLabelLister::Label.new(id: "Label_3", name: "Notaire", threads_total: 1)])

    assert_equal ["Label_3"], added.map(&:gmail_label_id)
    assert_equal [["lea@gmail.com", "Label_1", "Appartement"], ["lea@gmail.com", "Label_3", "Notaire"],
                  ["marc@gmail.com", "Label_2", "Banque de Marc"]],
                 project.project_labels.joins(:mail_account).order(:address, :gmail_label_id)
                        .pluck("mail_accounts.address", :gmail_label_id, :name)
  end
end
