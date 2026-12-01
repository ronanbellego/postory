require "test_helper"

class EmailTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "password123")
  end

  test "normalizes sender and recipient addresses" do
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: " Notaire@Etude.FR ",
                                 to_addresses: [" Lea@Example.com"], cc_addresses: ["AGENCE@immo.fr "])

    assert_equal "notaire@etude.fr", email.from_address
    assert_equal ["lea@example.com"], email.to_addresses
    assert_equal ["agence@immo.fr"], email.cc_addresses
  end

  test "does not require a mail account" do
    assert @user.emails.create!(message_id: "<2@example.com>", from_address: "a@b.fr").persisted?
  end

  test "attaches the raw .eml file" do
    email = @user.emails.create!(message_id: "<3@example.com>", from_address: "a@b.fr")
    email.raw.attach(io: StringIO.new("Subject: Test\n\nBonjour"), filename: "mail.eml", content_type: "message/rfc822")

    assert email.raw.attached?
  end

  test "can belong to several projects" do
    email = @user.emails.create!(message_id: "<4@example.com>", from_address: "a@b.fr")
    first = Project.create!(title: "Achat", inbound_token: "token-1")
    second = Project.create!(title: "Succession", inbound_token: "token-2")
    ProjectEmail.create!(project: first, email: email, added_by: @user)
    ProjectEmail.create!(project: second, email: email)

    assert_equal [first, second], email.projects.order(:id)
    assert_equal 1, @user.added_project_emails.count
  end
end
