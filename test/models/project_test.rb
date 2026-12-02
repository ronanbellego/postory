require "test_helper"

class ProjectTest < ActiveSupport::TestCase
  test "generates a unique inbound token" do
    first = Project.create!(title: "Achat appartement")
    second = Project.create!(title: "Succession")

    assert first.inbound_token.present?
    assert_not_equal first.inbound_token, second.inbound_token
  end

  test "requires a title" do
    project = Project.new

    assert_not project.valid?
    assert project.errors.of_kind?(:title, :blank)
  end

  test "rejects a duplicate inbound token" do
    first = Project.create!(title: "Achat appartement")
    duplicate = Project.new(title: "Autre", inbound_token: first.inbound_token)

    assert_not duplicate.valid?
    assert duplicate.errors.of_kind?(:inbound_token, :taken)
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
end
