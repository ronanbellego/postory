require "test_helper"

class EmailTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
  end

  test "normalizes sender and recipient addresses" do
    email = @user.emails.create!(message_id: "<1@example.com>", from_address: " Notaire@Etude.FR ",
                                 to_addresses: [" Lea@Example.com"], cc_addresses: ["AGENCE@immo.fr "])

    assert_equal "notaire@etude.fr", email.from_address
    assert_equal ["lea@example.com"], email.to_addresses
    assert_equal ["agence@immo.fr"], email.cc_addresses
  end

  test "requires a message id and a sender" do
    email = @user.emails.new

    assert_not email.valid?
    assert email.errors.of_kind?(:message_id, :blank)
    assert email.errors.of_kind?(:from_address, :blank)
  end

  test "rejects a duplicate message id" do
    @user.emails.create!(message_id: "<1@example.com>", from_address: "a@b.fr")

    assert_not @user.emails.new(message_id: "<1@example.com>", from_address: "c@d.fr").valid?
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
    first = Project.create!(title: "Achat")
    second = Project.create!(title: "Succession")
    ProjectEmail.create!(project: first, email: email, added_by: @user)
    ProjectEmail.create!(project: second, email: email)

    assert_equal [first, second], email.projects.order(:id)
    assert_equal 1, @user.added_project_emails.count
  end

  test "lists every address once, sender first" do
    email = @user.emails.new(from_address: "a@etude.fr", to_addresses: ["lea@example.com", "a@etude.fr"],
                             cc_addresses: ["b@banque.fr"])

    assert_equal ["a@etude.fr", "lea@example.com", "b@banque.fr"], email.addresses
  end

  test "has a topic without reply or forward prefixes" do
    assert_equal "Compromis corrigé", @user.emails.new(subject: "RE: TR : Compromis corrigé").topic
    assert_equal "Offre de prêt", @user.emails.new(subject: "Fwd: Offre de prêt").topic
    assert_equal "Relevé", @user.emails.new(subject: "Relevé").topic
  end
end
