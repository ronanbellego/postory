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

  test "keys each mail by the first mail of its thread" do
    first = @user.emails.create!(message_id: "<a@x>", from_address: "a@etude.fr")
    reply = @user.emails.create!(message_id: "<b@x>", from_address: "lea@example.com", in_reply_to: "<a@x>")
    reply_to_reply = @user.emails.create!(message_id: "<c@x>", from_address: "a@etude.fr", in_reply_to: "<b@x>")
    orphan = @user.emails.create!(message_id: "<d@x>", from_address: "a@etude.fr", in_reply_to: "<absent@x>")
    other_orphan = @user.emails.create!(message_id: "<e@x>", from_address: "a@etude.fr", in_reply_to: "<absent@x>")

    keys = Email.thread_keys([first, reply, reply_to_reply, orphan, other_orphan])

    assert_equal ["<a@x>"] * 3, keys.values_at(first.id, reply.id, reply_to_reply.id)
    assert_equal ["<absent@x>"] * 2, keys.values_at(orphan.id, other_orphan.id), "replies to a missing mail share a thread"
  end

  test "finds the mails where an address is sender, recipient or copy" do
    sent = @user.emails.create!(message_id: "<1@x>", from_address: "claire@etude.fr", to_addresses: ["lea@example.com"])
    received = @user.emails.create!(message_id: "<2@x>", from_address: "lea@example.com", to_addresses: ["claire@etude.fr"])
    copied = @user.emails.create!(message_id: "<3@x>", from_address: "banque@credit.fr", cc_addresses: ["claire@etude.fr"])
    @user.emails.create!(message_id: "<4@x>", from_address: "banque@credit.fr", to_addresses: ["lea@example.com"])

    assert_equal [sent, received, copied].sort_by(&:id), Email.involving("claire@etude.fr").order(:id).to_a
    assert_equal %w[from to cc], [sent, received, copied].map { |email| email.position_of("claire@etude.fr") }
    assert_nil sent.position_of("inconnu@example.com")
  end
end
