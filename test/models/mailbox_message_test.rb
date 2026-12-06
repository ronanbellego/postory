require "test_helper"

class MailboxMessageTest < ActiveSupport::TestCase
  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!")
    @marc = User.create!(email: "marc@example.com", password: "Password-123!")
    @lea_box = @lea.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
    @marc_box = @marc.mail_accounts.create!(provider: "gmail", address: "marc@gmail.com", status: "active")
    @email = @lea.emails.create!(message_id: "<1@notaire.fr>", from_address: "claire@notaire.fr")
  end

  test "keeps the Gmail ids and labels of each mailbox that received the same mail" do
    @email.mailbox_messages.create!(mail_account: @lea_box, gmail_message_id: "a1", gmail_thread_id: "t1",
                                    label_ids: ["Label_1"])
    @email.mailbox_messages.create!(mail_account: @marc_box, gmail_message_id: "b7", gmail_thread_id: "t9",
                                    label_ids: %w[Label_4 INBOX])

    assert_equal [["lea@gmail.com", "a1", "t1", ["Label_1"]], ["marc@gmail.com", "b7", "t9", %w[Label_4 INBOX]]],
                 @email.mailbox_messages.joins(:mail_account).order("mail_accounts.address")
                       .pluck("mail_accounts.address", :gmail_message_id, :gmail_thread_id, :label_ids)
    assert_equal 1, Email.count
  end

  test "knows a Gmail message only once per mailbox, but the same id may exist in another mailbox" do
    @email.mailbox_messages.create!(mail_account: @lea_box, gmail_message_id: "a1", gmail_thread_id: "t1")
    other = @lea.emails.create!(message_id: "<2@notaire.fr>", from_address: "claire@notaire.fr")

    duplicate = other.mailbox_messages.new(mail_account: @lea_box, gmail_message_id: "a1", gmail_thread_id: "t1")
    assert_not duplicate.valid?
    assert duplicate.errors.of_kind?(:gmail_message_id, :taken)
    assert other.mailbox_messages.new(mail_account: @marc_box, gmail_message_id: "a1", gmail_thread_id: "t1").valid?
  end

  test "requires the Gmail ids of the message and of its thread" do
    message = MailboxMessage.new(email: @email, mail_account: @lea_box)

    assert_not message.valid?
    assert message.errors.of_kind?(:gmail_message_id, :blank)
    assert message.errors.of_kind?(:gmail_thread_id, :blank)
  end

  test "finds the messages carrying one of the given labels" do
    tagged = @email.mailbox_messages.create!(mail_account: @lea_box, gmail_message_id: "a1", gmail_thread_id: "t1",
                                             label_ids: %w[INBOX Label_1])
    other = @lea.emails.create!(message_id: "<2@notaire.fr>", from_address: "claire@notaire.fr")
    other.mailbox_messages.create!(mail_account: @lea_box, gmail_message_id: "a2", gmail_thread_id: "t2",
                                   label_ids: ["Label_2"])

    assert_equal [tagged], MailboxMessage.labeled(%w[Label_1 Label_3]).to_a
    assert_empty MailboxMessage.labeled([])
  end

  test "goes away with its mail or its mailbox" do
    @email.mailbox_messages.create!(mail_account: @lea_box, gmail_message_id: "a1", gmail_thread_id: "t1")
    @email.mailbox_messages.create!(mail_account: @marc_box, gmail_message_id: "b7", gmail_thread_id: "t9")

    @marc_box.destroy!
    assert_equal ["a1"], MailboxMessage.pluck(:gmail_message_id)

    @email.destroy!
    assert_empty MailboxMessage.all
  end
end
